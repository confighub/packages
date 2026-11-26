# Roadmap

Each milestone ships on its own.

## 1. Repository, tooling and the first three packages

Done 2026-11-26. `argocd` v3.6.3, `flux` v2.10.1 and `sveltos` v1.18.0
render with installer v0.6.1. The update, test, publish and nightly scripts
were run on a laptop: publish against a local registry, nightly against a
scratch copy with one outdated package and one failing package.

The `argocd` package was imported from `packages/argocd` in
[confighub/installer](https://github.com/confighub/installer) at v3.4.2.

## 2. First publish

Done 2026-11-26. `argocd:v3.6.3`, `flux:v2.10.1` and `sveltos:v1.18.0` are
on GHCR, public and signed by the publish workflow, beside the tags without
the `v` that the first publish made. A dispatched nightly run with
nothing to update passed.

Left:

- A nightly run that finds an update. The next upstream release of any of the
  three is the test.
- `cub package install` of each into a Space, and applying each to a cluster.
  So far they are only rendered.
- Whether main gets a ruleset; the nightly workflow would need an exemption.

## 3. `cub cluster up` installs the controllers from these packages

Work in the `confighub` repository. `cub cluster up`, `attach` and
`controller-install` apply upstream's manifests by URL today. What they do
beyond that, and what each needs from a package:

- **Argo CD**: sets an `ignoreDifferences` entry in `argocd-cm`, and for a kind
  cluster sets `server.insecure` and a NodePort on `argocd-server`. `cub`
  installs upstream's `stable` tag, which the package version replaces.
- **Sveltos**: applies the Prometheus Operator's ServiceMonitor CRD first
  (the package declares it as an external requirement), applies the dashboard
  manifest (the `dashboard` component), creates a `platform-admin`
  ServiceAccount for the dashboard login, and sets a NodePort on `dashboard`.
- **Flux**: nothing beyond the manifest.

To decide there: whether these become components of the packages or stay
changes `cub` makes after install, and how a controller that is installed
from a Space gets into the cluster before any controller is there to sync it.

## 4. Helm charts

Add `type: helm` with the first chart-sourced package. See
[design.md](design.md#helm-charts).

## 5. Remove `packages/argocd` from the installer repository

Once `argocd` is published from here. The installer's docs and tests that use
it move to the published package or to an example.

## Later

- A version scheme for repackaging between upstream releases.
- Older upstream release lines.
- A `test.sh` per package that compares the render with upstream's own
  install manifest, resource for resource.
- Flux components per controller, so an install can leave out the image
  automation controllers.
