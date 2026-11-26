# ConfigHub packages

Installer packages of software that has no repository of ours to be published
from: Argo CD, Flux, Sveltos, and more to come. Each directory under
[`packages/`](packages) is one package, published as
`ghcr.io/confighub/packages/<name>:<version>`, where `cub` finds it by name:

```bash
cub package install argocd --space argocd-base --namespace argocd
cub package install flux:v2.10.1 --space flux-base --namespace flux-system
```

A package's version is the version of the software it installs. A nightly
workflow looks for new upstream releases and publishes a package for each.

| Package | Installs | Upstream |
| --- | --- | --- |
| [`argocd`](packages/argocd) | Argo CD | [argoproj/argo-cd](https://github.com/argoproj/argo-cd) |
| [`flux`](packages/flux) | Flux | [fluxcd/flux2](https://github.com/fluxcd/flux2) |
| [`sveltos`](packages/sveltos) | Sveltos | [projectsveltos/sveltos](https://github.com/projectsveltos/sveltos) |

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
