# metrics-server

[metrics-server](https://github.com/kubernetes-sigs/metrics-server) as an
installer package, from its Helm chart. The chart version it installs is the
`version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install metrics-server --space metrics-server-base --namespace metrics-server
```

metrics-server serves the resource metrics API, `metrics.k8s.io`, which the
Horizontal and Vertical Pod Autoscalers and `kubectl top` read.

## Upstream

The `metrics-server` chart from `https://kubernetes-sigs.github.io/metrics-server/`
(Apache-2.0), rendered by `update.sh` with `helm template` and
[`values.yaml`](values.yaml), as `bases/default/upstream/metrics-server.yaml`.
The values run it highly available, as metrics-server's high-availability
manifests do, and set its user, group and resources. Everything else is the
chart's default.

## Bases

| name | installs |
| --- | --- |
| `default` | metrics-server and its PodDisruptionBudget, its RBAC, its Service, the `v1beta1.metrics.k8s.io` APIService, the Namespace, and the namespace's NetworkPolicies. |

No components and no inputs.

## Its namespace

metrics-server installs into a namespace of its own, which enforces the
restricted Pod Security Standard, rather than `kube-system`, where the
system's own pods need more. One resource is in `kube-system` whatever the
namespace: the RoleBinding that lets metrics-server read the API server's
authentication configuration, which is there.

A cluster runs one metrics-server: one APIService serves `metrics.k8s.io`.
To move from a metrics-server in `kube-system`, remove that one as this one
is installed; the APIService then names this one's Service.

## What the package changes

The chart runs metrics-server as a non-root user with a `RuntimeDefault`
seccomp profile, every capability dropped and a read-only root filesystem.
The package makes the render pass ConfigHub's guardrails, with every
`cub manage` guardrail pack selected:

- Two replicas, which must run on different nodes, and a
  PodDisruptionBudget keeping one up, which lets a drain evict a pod that is
  not ready. A rolling update replaces one at a time without a surge pod,
  which would have no node to run on when there are as many nodes as
  replicas.
- It runs as the image's nonroot user and group, 65532, and the Namespace
  enforces the restricted Pod Security Standard.
- It requests and is limited to 200Mi of memory, with 100m of CPU requested
  and one CPU limited, and ephemeral storage for its logs and certificate.
  Its `/tmp` volume, which holds the certificate, is bounded.
- Its container falls back to its log for a termination message.
- The NetworkPolicies deny ingress to the namespace's pods except on 10250,
  where the API server calls metrics-server. The exception
  `netpol-no-allow-all-ingress` on `allow-api-server` records why the port is
  open to any source: the API server calls it from addresses a policy cannot
  name, such as a managed control plane's.

The optional checks that pin images by digest, ask each namespace for a
LimitRange and a ResourceQuota, and ask each workload for a
`VerticalPodAutoscaler` still warn.

## Update

```bash
tools/update metrics-server
tools/test metrics-server
```

`update.sh` needs `helm` on PATH.
