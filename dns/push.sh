#!/usr/bin/env bash

# Copyright 2019 The Kubernetes Authors.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# This runs as you, using your Google Cloud application default credentials.
# Dependencies are managed with uv (see pyproject.toml and uv.lock).

set -o nounset
set -o pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "${SCRIPT_DIR}/lib.sh"

ZONES=(
    k8s.io.
    kubernetes.io.
    x-k8s.io.
    k8s-e2e.com.
    k8s.dev.
    kubernetes.dev.
    etcd.io.
)

DRY_RUN=false
OCTODNS_CONFIG="octodns-config.yaml"
LOGS_PATH="${ARTIFACTS:-.}"

for arg in "$@"; do
    case "${arg}" in
        -d | --dry-run ) DRY_RUN=true ;;
        * ) echo "Unknown argument: ${arg}" >&2; exit 1 ;;
    esac
done

# uv is required to run octodns with the locked dependencies
if ! command -v uv &> /dev/null; then
    echo "Couldn't find uv, see https://docs.astral.sh/uv/getting-started/installation/"
    exit 1
fi

# Checking if LOGS_PATH is an existing directory and if we can write to it.
# Failing otherwise
if [[ ! -d "${LOGS_PATH}" ]] || [[ ! -w "${LOGS_PATH}" ]]; then
    echo "Can't write to LOGS_PATH (${LOGS_PATH}). Aborting"
    exit 1
fi

cd "${SCRIPT_DIR}"
if [[ ! -f "${OCTODNS_CONFIG}" ]] || [[ ! -d zone-configs ]]; then
    echo "CWD does not appear to have the configs needed: $(pwd)"
    exit 1
fi

uv sync --locked

# Where to hold processed configs for this run.
TMPCFG=$(mktemp -d /tmp/octodns.XXXXXX)
# Where to hold processed octodns config file with providers.config.directory
# set to directory with processed zone configs
TMP_OCTODNS_CFG=$(mktemp /tmp/octodns.XXXXXX)

echo "Using ${TMP_OCTODNS_CFG} as octodns config file"
precook_octodns_config "${OCTODNS_CONFIG}" "${TMPCFG}" "${TMP_OCTODNS_CFG}"

# Pre-cook our configs into $TMPCFG. Some zones have multiple files that need
# to be joined, for example.
echo "Using ${TMPCFG}/ for cooked config files"
precook_zone_configs "${TMPCFG}" "${ZONES[@]}"

# Pushes config to zones.
#   args: args to pass to octodns (e.g. --doit, --force, a list of zones)
push () {
    uv run --locked octodns-sync \
        --config-file="${TMP_OCTODNS_CFG}" \
        --log-stream-stdout \
        --debug \
        "$@"
}

echo "Dry-run to zones"
if ! push "${ZONES[@]}" > "${LOGS_PATH}/log.prod" 2>&1; then
    echo "Dry-run FAILED, halting; log follows:"
    echo "========================================="
    cat "${LOGS_PATH}/log.prod"
    exit 3
fi

if [ "${DRY_RUN}" = false ]; then
    echo "Pushing to zones"
    if ! push --doit "${ZONES[@]}" >> "${LOGS_PATH}/log.prod" 2>&1; then
        echo "Push FAILED, halting; log follows:"
        echo "========================================="
        cat "${LOGS_PATH}/log.prod"
        exit 3
    fi
    echo "Push SUCCEEDED"
fi
