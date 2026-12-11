#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors the External Secrets Operator at a chart version: the
# external-secrets chart rendered with helm template and values.yaml, as
# bases/default/upstream/external-secrets.yaml. The release is named
# external-secrets and installs into the external-secrets namespace, as the
# operator's docs do; the package sets the namespace again at install. The
# chart's CRDs are in its templates, so they are part of the render. Run it
# through tools/update.
#
# Needs helm (v3) on PATH.
#
# Usage: update.sh <chart version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="${here}/bases/default/upstream/external-secrets.yaml"

rm -rf "${here}/bases/default/upstream"
mkdir -p "$(dirname "$out")"
helm template external-secrets external-secrets \
  --repo "$(yq -r .repo "${here}/upstream.yaml")" --version "$version" \
  --namespace external-secrets --values "${here}/values.yaml" > "$out"
