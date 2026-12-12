#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors the External Secrets Operator at a chart version: the
# external-secrets chart rendered with helm template and values.yaml. The
# chart's CRDs are in its templates. They are rendered apart from the rest, as
# bases/default/upstream/crds.yaml, and everything else is
# bases/no-crds/upstream/external-secrets.yaml, so that the no-crds base is
# the default base without them. The release is named external-secrets and
# installs into the external-secrets namespace, as the operator's docs do; the
# package sets the namespace again at install. Run it through tools/update.
#
# Needs helm (v3) on PATH.
#
# Usage: update.sh <chart version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rest="${here}/bases/no-crds/upstream/external-secrets.yaml"
crds="${here}/bases/default/upstream/crds.yaml"

render() {
  helm template external-secrets external-secrets \
    --repo "$(yq -r .repo "${here}/upstream.yaml")" --version "$version" \
    --namespace external-secrets --values "${here}/values.yaml" "$@"
}

rm -rf "${here}/bases/default/upstream" "${here}/bases/no-crds/upstream"
mkdir -p "$(dirname "$rest")" "$(dirname "$crds")"
render --set installCRDs=false > "$rest"
render | yq 'select(.kind == "CustomResourceDefinition")' > "$crds"

# Disabling the CRDs must change nothing else, or the two bases would differ
# in more than the CRDs.
diff <(render | yq 'select(.kind != "CustomResourceDefinition")') <(yq 'select(.kind != null)' "$rest") > /dev/null \
  || die "external-secrets: the chart renders differently without its CRDs"
