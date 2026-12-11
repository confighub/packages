# ConfigHub packages

Installer packages of software that has no repository of ours to be published
from: Argo CD, Crossplane, Flux, Sveltos, the Tailscale operator, and more to come. Each directory under
[`packages/`](packages) is one package, published as
`ghcr.io/confighub/packages/<name>:<version>`, where `cub` finds it by name:

```bash
cub package install argocd --space argocd-base --namespace argocd
cub package install flux:v0.1.0 --space flux-base --namespace flux-system
```

Each package has a version of its own, and names the version of the software
it installs in its `installer.yaml`; the table below lists both. A nightly
workflow looks for new upstream releases and publishes a new package version
for each.

| Package | Installs | Upstream |
| --- | --- | --- |
| [`agent-substrate`](packages/agent-substrate) | Agent Substrate's control plane, at the version in its [`upstream.yaml`](packages/agent-substrate/upstream.yaml) | [agent-substrate/substrate](https://github.com/agent-substrate/substrate) |
| [`argocd`](packages/argocd) | Argo CD, at the version in its [`upstream.yaml`](packages/argocd/upstream.yaml) | [argoproj/argo-cd](https://github.com/argoproj/argo-cd) |
| [`crossplane`](packages/crossplane) | Crossplane, at the chart version in its [`upstream.yaml`](packages/crossplane/upstream.yaml), and optionally the AWS providers for EKS, EC2 and IAM | [crossplane chart](https://charts.crossplane.io/stable) |
| [`external-secrets`](packages/external-secrets) | The External Secrets Operator, at the chart version in its [`upstream.yaml`](packages/external-secrets/upstream.yaml) | [external-secrets chart](https://charts.external-secrets.io) |
| [`flux`](packages/flux) | Flux, at the version in its [`upstream.yaml`](packages/flux/upstream.yaml) | [fluxcd/flux2](https://github.com/fluxcd/flux2) |
| [`metrics-server`](packages/metrics-server) | metrics-server, at the chart version in its [`upstream.yaml`](packages/metrics-server/upstream.yaml) | [metrics-server chart](https://kubernetes-sigs.github.io/metrics-server/) |
| [`sveltos`](packages/sveltos) | Sveltos, at the version in its [`upstream.yaml`](packages/sveltos/upstream.yaml) | [projectsveltos/sveltos](https://github.com/projectsveltos/sveltos) |
| [`tailscale-operator`](packages/tailscale-operator) | The Tailscale Kubernetes operator, at the chart version in its [`upstream.yaml`](packages/tailscale-operator/upstream.yaml) | [tailscale-operator chart](https://pkgs.tailscale.com/helmcharts) |
| [`vpa`](packages/vpa) | The Vertical Pod Autoscaler's recommender, at the chart version in its [`upstream.yaml`](packages/vpa/upstream.yaml) | [vertical-pod-autoscaler chart](https://kubernetes.github.io/autoscaler) |

Packages are built with the [ConfigHub installer](https://github.com/confighub/installer);
its [author guide](https://github.com/confighub/installer/blob/main/docs/author-guide.md)
describes what a package is.

## Working on a package

The tools need `yq` (v4), `git`, `curl`, `gh` and the installer on PATH.
`tools/install-installer <dir>` installs the installer release the workflows
run.

```bash
tools/test                    # render every package, running its validators
tools/test flux               # one package
tools/latest flux             # the newest upstream version
tools/update flux             # move the package to it (working tree only)
tools/update flux v2.10.0     # or to a given version
tools/bump flux               # a new package version, for a change of our own
```

To try a package the way an operator gets it, without ConfigHub:

```bash
installer setup --pull packages/flux --work-dir work/flux --non-interactive --namespace flux-system
ls work/flux/out/manifests
```

[docs/design.md](docs/design.md) describes how the repository works and how to
add a package. [docs/roadmap.md](docs/roadmap.md) lists what is planned.

## License

MIT. The manifests each package vendors from its upstream are under that
upstream's license, named in the package's README.
