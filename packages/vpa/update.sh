#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors the Vertical Pod Autoscaler at a chart version: Kubernetes'
# vertical-pod-autoscaler chart rendered with helm template and values.yaml, as
# bases/default/upstream/vpa.yaml. The release is named vpa and installs into
# the vpa namespace; the package sets the namespace again at install. Run it
# through tools/update.
#
# Needs helm (v3) on PATH.
#
# Usage: update.sh <chart version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="${here}/bases/default/upstream/vpa.yaml"

rm -rf "${here}/bases/default/upstream"
mkdir -p "$(dirname "$out")"
helm template vpa vertical-pod-autoscaler \
  --repo "$(yq -r .repo "${here}/upstream.yaml")" --version "$version" \
  --namespace vpa --values "${here}/values.yaml" > "$out"
