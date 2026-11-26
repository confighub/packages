# Design

This repository builds and publishes installer packages for software that has
no repository of ours to publish them from. k8sbot, registrybot and the
ConfigHub server publish their own packages from their own repositories;
Argo CD, Flux, Sveltos and third-party Helm charts are published from here.

## Layout

```
packages/<name>/     one package each, published as ghcr.io/confighub/packages/<name>
tools/               the scripts every package shares
.github/workflows/   test, publish, nightly
docs/                this file and the roadmap
```

The directory name is the package name, the `metadata.name` in its
`installer.yaml`, and the last element of its OCI repository.

## A package directory

A package directory is the root of an installer package, plus the files that
build it from its upstream:

```
packages/flux/
├── installer.yaml       the package manifest
├── bases/default/
│   ├── kustomization.yaml
│   └── upstream/        vendored from upstream by update.sh
├── components/…         optional
├── README.md            what the package installs, its bases and components
├── upstream.yaml        where the package comes from, and at which version
├── update.sh            vendors upstream at a given version
├── test.sh              optional checks of its own
└── .installerignore     keeps upstream.yaml, update.sh and test.sh out of the bundle
```

`upstream.yaml`:

```yaml
type: github-release     # how the newest upstream version is found
repo: fluxcd/flux2
version: v2.10.1         # the upstream version vendored here; set by tools/update
namespace: flux-system   # the namespace upstream installs into; tools/test renders with it
```

`update.sh <upstream version>` replaces everything the package vendors with
upstream's files at that version, and nothing else. It is the one script that
is written per package, because sources differ: Flux is one file attached to
a GitHub release, Argo CD is four kustomize trees at a git tag, a Helm chart
is the output of `helm template`. `tools/lib.sh` has the helpers they share
(`fetch`, `fetch_git_paths`). Any change the package needs to make to an
upstream file is made by `update.sh`, so it is made again at the next version;
vendored files are never edited by hand. The Sveltos dashboard manifest loses
its Namespace this way.

Where the vendored files live follows from kustomize, which reads files only
from inside the directory of the kustomization that names them:

- Upstream files (Flux's `install.yaml`) go in an `upstream/` directory inside
  the base or component that uses them.
- Upstream kustomize trees (Argo CD's `manifests/base`) go in `upstream/` at
  the package root, and the bases name them as directories.

### Upstream is vendored in git

The upstream manifests are committed here and bundled into the package. An
update is then a commit whose diff shows what changed upstream, a package is
built from a commit with no network access, and a published version can be
traced to the commit that made it.

## Versions

A package's version is its upstream's version, with a leading `v` as in
every ConfigHub version: Flux v2.10.1 is `flux:v2.10.1`. An upstream that
writes its versions without the `v` gets one added. `upstream.yaml` holds
upstream's spelling and `installer.yaml` the package's; `tools/update` sets
both and `tools/test` checks they agree.

The first publish, on 2026-11-26, tagged the three packages without the `v`
(`argocd:3.6.3`, `flux:2.10.1`, `sveltos:1.18.0`). Those tags stay, beside
the `v` tags of the same versions.

Only the newest upstream release is tracked. A version is published once and
never overwritten.

Open: a change to the package itself between upstream releases (a new
component, a fixed transformer) has no version to be published as. See
[Open questions](#open-questions).

## Tools

| Script | Does |
| --- | --- |
| `tools/latest <package>` | Prints the newest upstream version, found as `upstream.yaml`'s `type` says. |
| `tools/update <package> [<version>]` | Runs the package's `update.sh` and records the version. Working tree only. |
| `tools/test [<package>…]` | Renders every base with the default components and with all of them (`installer setup`, which runs the package's validators), bundles the package, and runs its `test.sh`. Needs no ConfigHub server and no cluster. |
| `tools/publish [<package>…]` | Builds, pushes and signs each package whose version the registry does not have. Checks that a package on GHCR can be read anonymously. |
| `tools/nightly` | For each package with a newer upstream: update, test, commit. A failing package is put back and reported. |
| `tools/install-installer` | Installs the installer release pinned in `tools/versions.env`. |

All of them run on a laptop as they do in CI. `REGISTRY=localhost:5000/packages
SIGN=false tools/publish` publishes to a registry of your own.

## Workflows

- **test** runs `tools/test` on every pull request and push to main.
- **publish** runs on a push to main and runs `tools/publish`. A package
  whose version is already published is skipped, so the workflow publishes
  exactly the packages whose version a push changed. A new package, or a
  hand-made update, is published by merging it.
- **nightly** runs `tools/nightly`, pushes the commits it made to main, and
  runs `tools/publish`. An update that fails its tests is not committed; an
  issue is opened for it and the run ends red. The other packages are still
  updated and published.

The nightly workflow commits to main directly, with the workflow token. A
ruleset on main that requires pull requests has to exempt it.

Packages are signed keylessly with cosign, as k8sbot's is. The signing
identity is this repository's publish or nightly workflow.

## Names in ghcr.io/confighub/packages

`ghcr.io/confighub/packages/` is shared with the repositories that publish
their own package (`k8sbot`, `registrybot`, `confighub`). GHCR ties a package
to the repository that first pushed it, and refuses a push from another
repository's workflow token. A directory here named after a package another
repository owns therefore fails to publish, and changes nothing. The rule for
people: a package is published from its software's own repository when we
have one, and from here otherwise.

`cub` reads ConfigHub's packages without credentials, so `tools/publish`
checks after each push that the package can be read anonymously. The first
three packages were public from their first push. Should a new one come out
private, the check fails until it is made public in its GitHub package
settings.

## Adding a package

1. `installer init packages/<name>`, or copy the package most like it.
2. Write `upstream.yaml` and `update.sh`, and list them in `.installerignore`.
3. `tools/update <name>` vendors the newest upstream version.
4. Write the bases and components over the vendored files, and the README.
5. `tools/test <name>` until it renders.
6. Merge. The publish workflow publishes it.

## Helm charts

Planned, not built. A chart-sourced package is expected to look like the
others: `type: helm` in `upstream.yaml` with the chart's repository and name,
`tools/latest` reading the newest chart version, and an `update.sh` that runs
`helm template` with a values file kept in the package directory and vendors
the output. The installer does not run Helm at render time, so the chart is
rendered when the package is updated. The first chart will settle the release
name, how values map to components, and what to do with hooks and CRDs.

## Open questions

1. **Repackaging between upstream releases.** The package version equals the
   upstream version, so a fix to the package alone has no version of its own.
   Semver build metadata (`v3.6.3+1`) is not a valid OCI tag, and a prerelease
   (`v3.6.3-1`) sorts below `v3.6.3`. Until this is decided, a package-only
   change ships with the next upstream release.
2. **Older release lines.** Only the newest release is tracked. Argo CD
   maintains three minor lines at a time; patch releases of the older two are
   not packaged.
3. **Commit to main or pull request.** The nightly workflow commits updates
   that pass the tests straight to main. The alternative is a pull request per
   update, which needs an app token so that the pull request's checks run.
