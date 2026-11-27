# sveltos

[Sveltos](https://projectsveltos.github.io/sveltos/) as an installer package.
The Sveltos release it installs is the
`version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install sveltos --space sveltos-base --namespace projectsveltos
cub package install sveltos --space sveltos-base --namespace projectsveltos --select dashboard
```

## Upstream

From [projectsveltos/sveltos](https://github.com/projectsveltos/sveltos)
(Apache-2.0) at the tag named in `upstream.yaml`:

| vendored | upstream | changed |
| --- | --- | --- |
| `bases/default/upstream/manifest.yaml` | `manifest/manifest.yaml` | no |
| `components/dashboard/upstream/dashboard-manifest.yaml` | `manifest/dashboard-manifest.yaml` | its Namespace is removed; the base declares it |

## Bases

| name | installs |
| --- | --- |
| `default` | Sveltos for a management cluster: the controllers, their CRDs and RBAC, the Job that registers the management cluster, and the Namespace. |

## Components

| name | default | installs |
| --- | --- | --- |
| `dashboard` | no | The Sveltos dashboard and its backend. Logging in takes a ServiceAccount token, which the package does not create. |

## Requires

`manifest.yaml` holds ServiceMonitors for the controllers' metrics. The
cluster needs the Prometheus Operator's ServiceMonitor CRD
(`servicemonitors.monitoring.coreos.com`) before the package is applied.

## Update

```bash
tools/update sveltos
tools/test sveltos
```
