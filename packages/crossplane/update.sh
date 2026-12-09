#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors Crossplane at a chart version: the crossplane chart rendered with
# helm template and values.yaml, as bases/default/upstream/crossplane.yaml. The
# release is named crossplane and installs into the crossplane-system
# namespace, as Crossplane's docs do; the package sets the namespace again at
# install. The chart has no CRDs: Crossplane's init container installs them.
# Run it through tools/update.
#
# Needs helm (v3) on PATH.
#
# Usage: update.sh <chart version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="${here}/bases/default/upstream/crossplane.yaml"

rm -rf "${here}/bases/default/upstream"
mkdir -p "$(dirname "$out")"
helm template crossplane crossplane \
  --repo "$(yq -r .repo "${here}/upstream.yaml")" --version "$version" \
  --namespace crossplane-system --values "${here}/values.yaml" > "$out"
