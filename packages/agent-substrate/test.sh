#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Checks of the agent-substrate package that a render alone does not make. Run by
# tools/test, with RENDERS naming the directory that holds each render.

set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
init="${here}/bases/default/upstream/postgres-init.yaml"
failures=0
fail() {
  echo "agent-substrate: $*" >&2
  failures=$((failures + 1))
}

# Every setting upstream's role script reads is one update.sh gives psql. A new
# upstream version that adds one would otherwise fail only when PostgreSQL
# first starts on a cluster.
for var in $(grep -oE ":'[a-z_]+'" "$init" | tr -d ":'" | sort -u); do
  grep -q -- "--set=${var}=" "$init" || fail "the role script reads ${var}, which update.sh does not set"
done

for render in "${RENDERS}"/*/out/manifests; do
  # No image reference is left as upstream's build placeholder, and each of
  # upstream's own images is pinned at the release.
  if grep -rhE '^\s*-?\s*image:' "$render" | grep -E 'ko://|\$\{'; then
    fail "${render}: an image is still a build placeholder"
  fi
  if grep -rhE '^\s*-?\s*image: ghcr.io/agent-substrate/' "$render" | grep -vE ':v[0-9]+\.[0-9]+\.[0-9]+'; then
    fail "${render}: an upstream image has no release tag"
  fi
  # The package ships no Secret: the keys are the operator's to make.
  if ls "$render" | grep -q '^secret-'; then
    fail "${render}: renders a Secret"
  fi
done

[ "$failures" -eq 0 ]
