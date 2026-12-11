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

SHELL := /usr/bin/env bash
ZONES := k8s.io. kubernetes.io. x-k8s.io. k8s-e2e.com. k8s.dev. kubernetes.dev. etcd.io.
OCTODNS_CONFIG := octodns-config.yaml

validate-config: TMPCFG := $(shell mktemp -d /tmp/octodns.XXXXXX)
validate-config: TMP_OCTODNS_CFG := $(shell mktemp /tmp/octodns.XXXXXX)

default: validate-config

# Install the pinned dependencies from uv.lock into .venv
.PHONY: sync
sync:
	uv sync --locked

.PHONY: validate-config
validate-config: sync
	source ./lib.sh; \
	precook_zone_configs $(TMPCFG) $(ZONES); \
	precook_octodns_config_validate $(OCTODNS_CONFIG) $(TMPCFG) $(TMP_OCTODNS_CFG);
	uv run octodns-validate --config-file=$(TMP_OCTODNS_CFG)

.PHONY: push
push: sync
	$(CURDIR)/push.sh $(ARGS)

.PHONY: dry-run
dry-run: ARGS := --dry-run
dry-run: push
