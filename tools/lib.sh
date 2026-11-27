# Copyright (C) ConfigHub, Inc.
# SPDX-License-Identifier: MIT
#
# Shared by the scripts in tools/ and by each package's update.sh. Source it:
#
#   source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"            # from tools/
#   source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh" # from a package
#
# Needs yq (mikefarah, v4), curl and git on PATH.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGES_DIR="${REPO_ROOT}/packages"

# Where packages are published: <REGISTRY>/<package name>:<version>.
REGISTRY="${REGISTRY:-ghcr.io/confighub/packages}"

# The installer binary. tools/install-installer puts the pinned release on PATH.
INSTALLER="${INSTALLER:-installer}"

die() {
  echo "error: $*" >&2
  exit 1
}

# all_packages: the name of every package, one per line.
all_packages() {
  local d
  for d in "${PACKAGES_DIR}"/*/; do
    [ -f "${d}installer.yaml" ] && basename "$d"
  done
}

# package_dir <name>: the package's directory. Fails when there is none.
package_dir() {
  local dir="${PACKAGES_DIR}/$1"
  [ -f "${dir}/installer.yaml" ] || die "no package \"$1\" (${dir}/installer.yaml is missing)"
  [ -f "${dir}/upstream.yaml" ] || die "package \"$1\" has no upstream.yaml"
  echo "$dir"
}

# upstream_field <name> <field>: a field of the package's upstream.yaml, empty
# when it is not set.
upstream_field() {
  yq -r ".$2 // \"\"" "$(package_dir "$1")/upstream.yaml"
}

# package_version <name>: the version the package is published as.
package_version() {
  yq -r .installerMetadata.version "$(package_dir "$1")/installer.yaml"
}

# The annotation in installer.yaml that names the upstream version a package
# installs.
UPSTREAM_ANNOTATION="packages.confighub.com/upstream-version"

# set_upstream_version <name> <upstream version>: records the upstream version
# in upstream.yaml and in installer.yaml's annotation.
set_upstream_version() {
  local dir
  dir="$(package_dir "$1")"
  V="$2" yq -i '.version = strenv(V)' "${dir}/upstream.yaml"
  K="$UPSTREAM_ANNOTATION" V="$2" yq -i '.metadata.annotations[strenv(K)] = strenv(V)' "${dir}/installer.yaml"
}

# bump_level <old upstream version> <new upstream version>: major, minor or
# patch, the part of the upstream version that changed. minor when either
# version is not three numbers.
bump_level() {
  local re='^v?([0-9]+)\.([0-9]+)\.([0-9]+)$' o1 o2
  [[ $1 =~ $re ]] || { echo minor; return; }
  o1=${BASH_REMATCH[1]} o2=${BASH_REMATCH[2]}
  [[ $2 =~ $re ]] || { echo minor; return; }
  if [ "${BASH_REMATCH[1]}" != "$o1" ]; then
    echo major
  elif [ "${BASH_REMATCH[2]}" != "$o2" ]; then
    echo minor
  else
    echo patch
  fi
}

# bump_version <name> <major|minor|patch>: raises the package's own version in
# installer.yaml, and prints the new one.
bump_version() {
  local dir version re='^v([0-9]+)\.([0-9]+)\.([0-9]+)$'
  dir="$(package_dir "$1")"
  version="$(package_version "$1")"
  [[ $version =~ $re ]] || die "$1: version \"${version}\" is not vX.Y.Z"
  local major=${BASH_REMATCH[1]} minor=${BASH_REMATCH[2]} patch=${BASH_REMATCH[3]}
  case "$2" in
    major) major=$((major + 1)) minor=0 patch=0 ;;
    minor) minor=$((minor + 1)) patch=0 ;;
    patch) patch=$((patch + 1)) ;;
    *) die "bump is major, minor or patch, not \"$2\"" ;;
  esac
  version="v${major}.${minor}.${patch}"
  V="$version" yq -i '.installerMetadata.version = strenv(V)' "${dir}/installer.yaml"
  echo "$version"
}

# fetch <url> <file>: downloads url to file.
fetch() {
  mkdir -p "$(dirname "$2")"
  curl -fsSL --retry 3 -o "$2" "$1"
}

# fetch_git_paths <repo url> <tag> <dest dir> <path>...: copies directories of
# a git repository at a tag into dest, each under its own last path element
# (manifests/base lands in <dest>/base). Whatever dest held is replaced.
fetch_git_paths() {
  local url=$1 tag=$2 dest=$3
  shift 3
  local clone
  clone="$(mktemp -d)"
  git clone --quiet --depth 1 --branch "$tag" --filter=blob:none --sparse "$url" "$clone" 2>/dev/null \
    || die "clone ${url} at ${tag}"
  git -C "$clone" sparse-checkout set --no-cone "$@" >/dev/null
  rm -rf "$dest"
  mkdir -p "$dest"
  local p
  for p in "$@"; do
    [ -d "${clone}/${p}" ] || die "${url} at ${tag} has no ${p}"
    cp -R "${clone}/${p}" "${dest}/$(basename "$p")"
  done
  rm -rf "$clone"
}
