# vpa

The [Vertical Pod Autoscaler](https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler)'s
recommender as an installer package, from Kubernetes' Helm chart. The chart
version it installs is the `version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install vpa --space vpa-base --namespace vpa
```

## Upstream

The `vertical-pod-autoscaler` chart from `https://kubernetes.github.io/autoscaler`
(Apache-2.0), rendered by `update.sh` with `helm template` and
[`values.yaml`](values.yaml), as `bases/default/upstream/vpa.yaml`. The values
leave out the updater and the admission controller, name the resources
`vpa-*`, and set the recommender's group and resources. Everything else is the
chart's default.

## Bases

| name | installs |
| --- | --- |
| `default` | The recommender Deployment and its PodDisruptionBudget, its RBAC, the `VerticalPodAutoscaler` and `VerticalPodAutoscalerCheckpoint` CRDs, the Namespace, and the namespace's NetworkPolicy. |

No components and no inputs.

## The recommender alone

The recommender watches pods' usage and writes what each
`VerticalPodAutoscaler` recommends into its status. Nothing in the package
changes a pod: the updater, which evicts pods to resize them, and the
admission controller, which rewrites their requests as they are created, are
left out. A workload's requests stay what its configuration says, and a
`VerticalPodAutoscaler` is written with `updateMode: "Off"`; a change of
requests is made in the configuration, from the recommendation.

The recommender reads usage from the resource metrics API, so the cluster
needs metrics-server, which the package does not install.

It does not recommend below 10m of CPU and 32Mi of memory per pod, set with
the recommender's `--pod-recommendation-min-cpu-millicores` and
`--pod-recommendation-min-memory-mb` arguments. Its defaults, 25m and 250Mi,
are more than many small pods use, and a recommendation at that floor would
raise their requests rather than follow their usage.

It recomputes recommendations, and samples pods' usage, every 2 minutes
(`--recommender-interval`) rather than the default minute. That halves how often
each `VerticalPodAutoscaler`'s status is written, and so how often anything
copying it, such as k8sbot observing it into ConfigHub, writes too.

## What the package changes

The chart runs the recommender as a non-root user with a `RuntimeDefault`
seccomp profile, every capability dropped and a read-only root filesystem.
The package makes the render pass ConfigHub's guardrails, with every
`cub manage` guardrail pack selected:

- The recommender runs as group 65534 too, rather than the image's root
  group, and the Namespace enforces the restricted Pod Security Standard.
- It requests and is limited to 500Mi of memory, with 50m of CPU requested,
  200m limited, and ephemeral storage for its logs. The chart sets none.
- Its container falls back to its log for a termination message.
- A NetworkPolicy denies all ingress to the namespace's pods. The
  recommender serves nothing but its metrics and health checks, and the
  kubelet's probes are always allowed.
- `rbac-no-wildcards` is excepted, with its reason, on the
  `vpa-recommender-target-reader` ClusterRole: a `VerticalPodAutoscaler` can
  target any kind with a scale subresource, so the recommender reads the
  scale subresource of every kind in every API group.

The optional checks that pin images by digest, ask each namespace for a
LimitRange and a ResourceQuota, and ask each workload for a
`VerticalPodAutoscaler` still warn.

## Update

```bash
tools/update vpa
tools/test vpa
```

`update.sh` needs `helm` on PATH.
