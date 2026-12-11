# Zone configs

Each zone has one file `$zone.yaml`, or several files `$zone._N_*.yaml` which
are concatenated in order before being pushed by OctoDNS.

Be careful with NS records: every NS record creates a delegation to another
zone, and a delegation to a zone we do not control can be hijacked. Only add NS
records for zones we own and manage.
