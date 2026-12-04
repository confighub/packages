#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors the Tailscale Kubernetes operator at a chart version: the
# tailscale-operator chart rendered with helm template and values.yaml, as
# bases/default/upstream/tailscale-operator.yaml. The release is named
# tailscale-operator and installs into the tailscale namespace, as Tailscale's
# docs do; the package sets the namespace again at install. The chart renders
# its CRDs as templates, so they are in the output. Run it through tools/update.
#
# Needs helm (v3) on PATH.
#
# Usage: update.sh <chart version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="${here}/bases/default/upstream/tailscale-operator.yaml"

rm -rf "${here}/bases/default/upstream"
mkdir -p "$(dirname "$out")"
helm template tailscale-operator tailscale-operator \
  --repo "$(yq -r .repo "${here}/upstream.yaml")" --version "$version" \
  --namespace tailscale --values "${here}/values.yaml" > "$out"
