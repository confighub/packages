# flux

[Flux](https://fluxcd.io/) as an installer package. The Flux release it installs is the
`version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install flux --space flux-base --namespace flux-system
```

## Upstream

The `install.yaml` attached to the
[fluxcd/flux2](https://github.com/fluxcd/flux2) release (Apache-2.0) named in
`upstream.yaml`, unchanged, as `bases/default/upstream/install.yaml`.

## Bases

| name | installs |
| --- | --- |
| `default` | The source, kustomize, helm, notification, image-reflector and image-automation controllers and the source-watcher, their CRDs and RBAC, the Namespace, its NetworkPolicies and ResourceQuota. |

No components and no inputs.

## Namespace

Install into `flux-system`. The namespace is set on every resource, but the
controllers are started with `--events-addr` naming the notification
controller in `flux-system`, which the package does not rewrite.

## Update

```bash
tools/update flux
tools/test flux
```
