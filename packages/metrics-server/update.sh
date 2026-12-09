#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors metrics-server at a chart version: the kubernetes-sigs metrics-server
# chart rendered with helm template and values.yaml, as
# bases/default/upstream/metrics-server.yaml. The release is named
# metrics-server and installs into the metrics-server namespace; the package
# sets the namespace again at install. Run it through tools/update.
#
# Needs helm (v3) on PATH.
#
# Usage: update.sh <chart version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="${here}/bases/default/upstream/metrics-server.yaml"

rm -rf "${here}/bases/default/upstream"
mkdir -p "$(dirname "$out")"
helm template metrics-server metrics-server \
  --repo "$(yq -r .repo "${here}/upstream.yaml")" --version "$version" \
  --namespace metrics-server --values "${here}/values.yaml" > "$out"
