# argocd

[Argo CD](https://argo-cd.readthedocs.io/) as an installer package. The Argo CD release it installs is the
`version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install argocd --space argocd-base --namespace argocd
```

## Upstream

Manifests are vendored from
[argoproj/argo-cd](https://github.com/argoproj/argo-cd) (Apache-2.0), at the
tag named in `upstream.yaml`, under `upstream/`:

| vendored | upstream |
| --- | --- |
| `upstream/base/` | `manifests/base/` |
| `upstream/cluster-rbac/` | `manifests/cluster-rbac/` |
| `upstream/crds/` | `manifests/crds/` |
| `upstream/ha/` | `manifests/ha/` |

`upstream/` is upstream's files unchanged, written by `update.sh`. The four
`bases/*/kustomization.yaml` files in this package each compose those
upstream trees the same way upstream's own `cluster-install/`,
`namespace-install/`, `ha/cluster-install/`, `ha/namespace-install/`
kustomizations do, but they also declare the version-pinned `images:`
block so `--set-image` works. Each base renders the resources of upstream's pre-rendered `install.yaml` /
`namespace-install.yaml` / `ha/install.yaml` / `ha/namespace-install.yaml`,
plus the Namespace, which the installer adds.

## Critical customization decisions

These are the small set of choices an operator makes at install time;
everything else is post-install ConfigHub mutation (`set-replicas`,
`set-container-image`, `set-env`, `set-yq` on `argocd-cm`, …).

| decision | how |
| --- | --- |
| install scope (cluster-admin vs namespace-only) | base selection: `cluster-install` vs `namespace-install` |
| HA or single-replica | base selection: `ha-cluster-install` / `ha-namespace-install` vs the non-HA pair |
| target namespace | `installer setup --namespace <name>` (defaults to `argocd` per upstream convention) |
| image / version override | `installer setup --set-image quay.io/argoproj/argocd=<ref>` |
| include CRDs | implicit in base choice — the `cluster-install` bases include them, the `namespace-install` bases don't |

Decisions explicitly deferred to post-install:

- `argocd-cm` contents (RBAC, repos, clusters, SSO, ignoreResourceUpdates)
- `argocd-cmd-params-cm` runtime flags (server insecure, log format, …)
- Per-component resource requests / limits, replica counts
- Dex, ApplicationSet, Notifications, Commit-server enable/disable
  (all are part of the upstream `base/` and ship enabled — disable by
  scaling the Deployment to 0 or deleting the Unit post-install)

## Bases

| name | resources | use when |
| --- | --- | --- |
| `cluster-install` (default) | 59 | ArgoCD deploys to the cluster it runs in |
| `namespace-install` | 50 | ArgoCD deploys only to external clusters via inputted creds |
| `ha-cluster-install` | 70 | production, same-cluster deploys (needs ≥3 nodes) |
| `ha-namespace-install` | 61 | production, external-cluster only (needs ≥3 nodes) |

The HA bases bundle [DandyDeveloper/charts redis-ha](https://github.com/DandyDeveloper/charts)
rendered as plain YAML (vendored as
`upstream/ha/redis-ha/chart/upstream.yaml`).

## Inputs

| name | default | notes |
| --- | --- | --- |
| (namespace) | `argocd` | passed via `installer setup --namespace argocd` |

No declared inputs — namespace + the four-base choice + the optional
`--set-image` flag cover the install-time decisions. Operators who
want to tune anything else should `installer upload` first and then
edit the resulting ConfigHub Units.

## Quick start

```bash
# Render against the default cluster-install base.
mkdir -p /tmp/argocd && cd /tmp/argocd
installer setup \
  --pull packages/argocd \
  --non-interactive \
  --namespace argocd

# Deploy.
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f out/manifests/

# Watch it come up.
kubectl -n argocd get pods -w
```

For HA on a multi-node cluster:

```bash
installer setup --pull packages/argocd \
  --base ha-cluster-install --namespace argocd --non-interactive
```

To pin a different image (e.g. mirror or patch version):

```bash
installer setup --pull packages/argocd \
  --non-interactive --namespace argocd \
  --set-image quay.io/argoproj/argocd=registry.example.com/argoproj/argocd:v3.6.3
```

## Update

```bash
tools/update argocd            # to the newest Argo CD release
tools/update argocd v3.6.3     # or to a given one
tools/test argocd
```

`update.sh` copies `manifests/base`, `cluster-rbac`, `crds` and `ha` from
argoproj/argo-cd at the release's tag into `upstream/`, and sets the pinned
image tag in each base.
