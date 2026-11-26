#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors Argo CD at an upstream version: the kustomize trees under manifests/
# in argoproj/argo-cd at the release's tag, unchanged, as upstream/. The bases
# compose them the way upstream's own install kustomizations do, and each pins
# the argocd image at the release, so that is set here too. Run it through
# tools/update.
#
# Usage: update.sh <upstream version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fetch_git_paths https://github.com/argoproj/argo-cd.git "$version" "${here}/upstream" \
  manifests/base manifests/cluster-rbac manifests/crds manifests/ha

for kustomization in "${here}"/bases/*/kustomization.yaml; do
  V="$version" yq -i '(.images[] | select(.name == "quay.io/argoproj/argocd") | .newTag) = strenv(V)' "$kustomization"
done
