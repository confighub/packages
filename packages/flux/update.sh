#!/usr/bin/env bash
# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Vendors Flux at an upstream version: the install.yaml of the flux2 release,
# unchanged, as bases/default/upstream/install.yaml. Run it through tools/update.
#
# Usage: update.sh <upstream version>

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

version=$1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

rm -rf "${here}/bases/default/upstream"
fetch "https://github.com/fluxcd/flux2/releases/download/${version}/install.yaml" "${here}/bases/default/upstream/install.yaml"
