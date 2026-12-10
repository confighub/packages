#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors Agent Substrate at an upstream version: the install manifests of
# agent-substrate/substrate at the release's tag, as bases/default/upstream/.
# Upstream installs them with its own tool, ate-setup, which builds every image
# from source and fills the references in; a release publishes the same images
# to ghcr.io/agent-substrate/substrate, so the two placeholder forms upstream's
# manifests use (ko://<go import path> and ${ENVOY_DATAPLANE_IMAGE}) are
# replaced here with those image names. The base pins them at the release.
# Run it through tools/update.
#
# Usage: update.sh <upstream version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
upstream="${here}/bases/default/upstream"
registry=ghcr.io/agent-substrate/substrate

fetch_git_paths https://github.com/agent-substrate/substrate.git "$version" "$upstream" \
  manifests/ate-install manifests/egress-credential-injection pkg/postgressetup

# Only manifests and the role script are vendored.
find "$upstream" -type f ! -name '*.yaml' ! -name '*.sql' -delete
find "$upstream" -type d -empty -delete

# A release names each image after the last element of its import path.
while IFS= read -r file; do
  sed -i.bak -E \
    -e "s#ko://go\.ate\.dev/substrate/cmd/([a-z0-9-]+/)*([a-z0-9-]+)#${registry}/\2#g" \
    -e "s#\\\$\\{ENVOY_DATAPLANE_IMAGE\\}#${registry}/envoy-dataplane#g" \
    "$file"
  rm -f "${file}.bak"
done < <(grep -rlE 'ko://|ENVOY_DATAPLANE_IMAGE' "$upstream")

# The role script, as a ConfigMap the bundled PostgreSQL runs on its first
# start. The psql settings are those of DefaultConfig in pkg/postgressetup:
# roles that log in with certificates, so the passwords are empty. test.sh
# checks that every setting the script reads is given here.
{
  cat <<'YAML'
apiVersion: v1
kind: ConfigMap
metadata:
  name: postgres-init
  namespace: ate-system
data:
  10-substrate-roles.sh: |
    psql --no-psqlrc --single-transaction --set=ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname atepg \
      --set=substrate_schema=substrate \
      --set=substrate_owner_role=substrate_owner \
      --set=substrate_owner_user=substrate_owner_user \
      --set=substrate_owner_password= \
      --set=substrate_readwrite_role=substrate_readwrite \
      --set=substrate_readwrite_user=substrate_readwrite_user \
      --set=substrate_readwrite_password= \
      --file=/docker-entrypoint-initdb.d/substrate-roles.sql.txt
  substrate-roles.sql.txt: |
YAML
  sed 's/^/    /' "${upstream}/postgressetup/setup.sql"
} > "${upstream}/postgres-init.yaml"
rm -rf "${upstream}/postgressetup"

V="$version" yq -i '(.images[] | select(.name == "ghcr.io/agent-substrate/substrate/*") | .newTag) = strenv(V)' \
  "${here}/bases/default/kustomization.yaml"
