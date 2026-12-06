# tailscale-operator

The [Tailscale Kubernetes operator](https://tailscale.com/kb/1236/kubernetes-operator)
as an installer package, from its Helm chart. The chart version it installs is
the `version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install tailscale-operator --space tailscale-operator-base --namespace tailscale
```

## Upstream

The `tailscale-operator` chart from `https://pkgs.tailscale.com/helmcharts`
(BSD-3-Clause), rendered by `update.sh` with `helm template` and
[`values.yaml`](values.yaml), as `bases/default/upstream/tailscale-operator.yaml`.
The values set the login server, which the chart leaves empty, and take the
images from GHCR with `IfNotPresent`. Everything else is the chart's default.

## Bases

| name | installs |
| --- | --- |
| `default` | The operator Deployment, its RBAC, the ServiceAccount of the proxies it creates, the `tailscale` IngressClass, the CRDs, and the Namespace. |

No components and no inputs.

## What the package changes

The chart sets no security context and no resources. The package's
transformers make the render pass ConfigHub's guardrails:

- The operator gets the restricted pod and container security context
  defaults, requests of 50m CPU and 128Mi memory, and limits of twice that.
  Its ServiceAccount token stays mounted, because it calls the Kubernetes API.
- The root filesystem is read-only, so the operator gets an `emptyDir` at
  `/tmp` (128Mi) and `HOME=/tmp`. Its in-process Tailscale node keeps its files under
  `$HOME/.config`.
- The Namespace enforces the `privileged` Pod Security level and warns at
  `restricted`. The proxies the operator creates there run a privileged init
  container and use a TUN device.
- Guardrail exceptions, as `exceptions.guardrails.confighub.com/<rule>`
  annotations with their reasons: `namespace-not-privileged` on the
  Namespace; `rolling-update` and `replicas` (the operator is a singleton,
  one replica, replaced rather than rolled) and `no-credentials-in-env` (the variables hold a file path
  and a Secret name) on the Deployment; `rbac-endpoints-edit` and
  `rbac-secrets-access` on the operator's Role.

## Before it runs

The operator signs in with a Tailscale OAuth client, read from a Secret named
`operator-oauth` in its namespace with the keys `client_id` and
`client_secret`. The package does not create it: create it in the cluster, or
from a secret store with an ExternalSecret beside the package's Units. Every
operator on a tailnet needs its own hostname, the `OPERATOR_HOSTNAME`
variable of the Deployment (`tailscale-operator` by default); set it on each
cluster's variant.

## Update

```bash
tools/update tailscale-operator
tools/test tailscale-operator
```

`update.sh` needs `helm` on PATH.
