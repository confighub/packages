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

Done 2026-11-26. The three packages were published to GHCR, public and
signed by the publish workflow, at their upstream versions. A dispatched
nightly run with nothing to update passed.

On 2026-11-27 the packages moved to versions of their own
([design.md](design.md#versions)) and were published again as `argocd:v0.1.0`,
`flux:v0.1.0` and `sveltos:v0.1.0`.

Left:

- A nightly run that finds an update. The next upstream release of any of the
  three is the test.
- Whether main gets a ruleset; the nightly workflow would need an exemption.

### On a cluster

Run 2026-11-27 with the packages at their upstream versions, ConfigHub
v0.11.23 and one kind cluster per controller. Each package was installed into
a Space with `cub package install`, the Space's Units were applied with
`kubectl`, the cluster was attached with `cub cluster attach --no-install`,
and a variant of the Space was then released to the same cluster, so that the
controller manages its own install.

- **Flux** came up, synced Releases, and manages its own install.
- **Sveltos** did the same, once the ServiceMonitor CRD it requires was
  applied first.
- **Argo CD** needed three fixes:
  - `argocd-secret` and `argocd-notifications-secret` are Secrets with no
    data, which the installer leaves out of the Space like any Secret.
    `argocd-server` and dex do not start without them. No Secret goes into
    ConfigHub, so `cub` will apply the Secrets the package renders to the
    cluster when it installs the controller, creating those that are absent.
  - Six workloads get a ConfigMap hash annotation that is never filled in,
    because two of Argo CD's ConfigMaps have no data. The placeholder gate of
    an attached cluster then refuses the Release. Fixed in ConfigHub on
    2026-11-27: a ConfigMap with no data has a hash. It needs a server
    release with that fix.
  - Argo CD cannot apply its own `applicationsets` CRD client-side. Fixed in
    `argocd:v0.1.0`, which annotates the CRD for server-side apply.

## 3. `cub cluster up` installs the controllers from these packages

Work in `cub`. `cub cluster up`, `attach` and `controller-install` apply
upstream's manifests by URL today. Decided 2026-11-27:

- `cub` installs the controller's package into a base Space, renders it from
  there and applies it with `kubectl`, then attaches the cluster as today.
- After attaching, `cub` creates a variant of the base Space on the cluster,
  so the controller manages its own install and an upgrade is a
  `cub package install` and a Release.
- What `cub` changes in the cluster after installing today becomes components
  of the packages, which `cub` selects. A change made in the cluster would be
  undone by the controller's next sync.
- `cub` installs the newest package, or the package version it is given.

The components to add:

- **Argo CD**: the `ignoreDifferences` entry in `argocd-cm`; for a kind
  cluster, `server.insecure` and a NodePort on `argocd-server`.
- **Sveltos**: the `platform-admin` ServiceAccount for the dashboard login,
  and a NodePort on `dashboard`. The dashboard itself is the `dashboard`
  component already. `cub` applies the ServiceMonitor CRD first, which the
  package declares as an external requirement.
- **Flux**: none.

The Argo CD components are in `argocd:v0.2.0`: `confighub` and `nodeport`,
with the node port as the `server_node_port` input. Argo CD is done first,
then Flux and Sveltos on the same code.

## 4. Helm charts

`type: helm` added with the first chart-sourced package, `tailscale-operator`
v0.1.0 (chart 1.106.4). See [design.md](design.md#helm-charts). Installed into
a ConfigHub Space with the guardrail packs selected, its Units had no gates and
no warnings. Not yet run on a cluster.

Left: what to do with chart hooks, when a chart has them.

## 5. Remove `packages/argocd` from the installer repository

Once `argocd` is published from here. The installer's docs and tests that use
it move to the published package or to an example.

## Later

- Older upstream release lines.
- A `test.sh` per package that compares the render with upstream's own
  install manifest, resource for resource.
- Flux components per controller, so an install can leave out the image
  automation controllers.
