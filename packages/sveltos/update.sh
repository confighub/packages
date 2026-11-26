#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors Sveltos at an upstream version: manifest/manifest.yaml and
# manifest/dashboard-manifest.yaml of projectsveltos/sveltos at the release's
# tag. manifest.yaml is unchanged. dashboard-manifest.yaml loses its Namespace,
# which manifest.yaml declares too: kustomize refuses the same resource twice.
# Run it through tools/update.
#
# Usage: update.sh <upstream version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
raw="https://raw.githubusercontent.com/projectsveltos/sveltos/${version}/manifest"

rm -rf "${here}/bases/default/upstream" "${here}/components/dashboard/upstream"
fetch "${raw}/manifest.yaml" "${here}/bases/default/upstream/manifest.yaml"
dashboard="${here}/components/dashboard/upstream/dashboard-manifest.yaml"
fetch "${raw}/dashboard-manifest.yaml" "$dashboard"
yq -i 'select(. != null and .kind != "Namespace")' "$dashboard"
