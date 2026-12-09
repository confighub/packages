# crossplane

[Crossplane](https://www.crossplane.io) as an installer package, from its Helm
chart. The chart version it installs is the `version` in
[`upstream.yaml`](upstream.yaml).

```bash
cub package install crossplane --space crossplane-base --namespace crossplane-system
cub package install crossplane --space crossplane-base --namespace crossplane-system --select aws
```

## Upstream

The `crossplane` chart from `https://charts.crossplane.io/stable`
(Apache-2.0), rendered by `update.sh` with `helm template` and
[`values.yaml`](values.yaml), as `bases/default/upstream/crossplane.yaml`. The
values harden the security context of both Deployments. Everything else is the
chart's default. The chart has no CRDs: Crossplane's init container installs
them when it starts.

## Bases

| name | installs |
| --- | --- |
| `default` | Crossplane and its RBAC manager, their RBAC, the aggregated ClusterRoles for people, the webhook Service, the Namespace, a default DeploymentRuntimeConfig, and the namespace's NetworkPolicies. |

## Components

| name | installs |
| --- | --- |
| `aws` | The [crossplane-contrib AWS providers](https://github.com/crossplane-contrib/provider-upjet-aws) for EKS, EC2 and IAM, at the version in [`components/aws/providers.yaml`](components/aws/providers.yaml), and the `default` ProviderConfig. Crossplane installs the family provider they depend on. These are what the Units `cub eks-cp` generates need. |

No inputs.

The provider version is not updated with the chart: `tools/update` moves only
the chart, so the providers are moved by hand.

## What the package changes

The package makes the render pass ConfigHub's guardrails, with every
`cub manage` guardrail pack selected:

- Both Deployments and their init containers run with the restricted Pod
  Security Standard's settings: non-root, a `RuntimeDefault` seccomp profile,
  every capability dropped, no privilege escalation, a read-only root
  filesystem. The Namespace enforces `restricted`.
- The `default` DeploymentRuntimeConfig gives the providers and functions
  Crossplane installs the same seccomp profile and dropped capabilities.
  Crossplane's own default has neither, so the namespace would refuse their
  pods.
- Crossplane gets a readiness probe on `/readyz`, which is ready once its
  webhook server has started. The chart gives it only a startup probe.
- Every container falls back to its log for a termination message.
- The NetworkPolicies deny ingress to the namespace's pods except on 9443,
  where Crossplane serves its webhooks, the providers their conversion
  webhooks, and the functions the gRPC endpoint Crossplane calls.
- The chart writes the cache volumes' `medium` as null, which the cluster
  does not keep; the package drops it, so the config matches what is live.
- Guardrail exceptions, as `exceptions.guardrails.confighub.com/<rule>`
  annotations with their reasons:
  - `no-credentials-in-env` on Crossplane's Deployment: its variables hold
    Secret names.
  - `rbac-no-wildcards` and `rbac-secrets-access` on Crossplane's own
    ClusterRole: it installs CRDs of any name, manages every kind in its API
    groups, and keeps its webhook certificates in Secrets.
  - `rbac-no-wildcards` and `rbac-no-privilege-escalation` on the RBAC
    manager's: it creates and binds a ClusterRole for each provider.
  - `rbac-no-wildcards`, plus `rbac-secrets-access` where they grant it, on
    the ClusterRoles aggregated into `crossplane-admin`, `-edit`, `-view` and
    `-browse`, the roles for people.
  - `netpol-no-allow-all-ingress` on `allow-webhooks`: the API server calls
    the webhooks from addresses a policy cannot name.

The DeploymentRuntimeConfig, the Providers and the ProviderConfig are custom
resources whose CRDs Crossplane or a provider installs once it is running.
They carry Argo CD sync waves and `SkipDryRunOnMissingResource`, so one sync
applies them after Crossplane, and the ProviderConfig after the providers.
Applied with `kubectl`, they need a second `kubectl apply` once the CRDs are
there.

## Before it runs

Crossplane's pods mount three Secrets: `crossplane-root-ca`,
`crossplane-tls-server` and `crossplane-tls-client`. The chart creates them
empty, and Crossplane's init container fills them in. A pod's containers, its
init containers included, do not start until the Secrets its volumes name
exist, so Crossplane cannot create them itself.

ConfigHub keeps no Secrets, so `cub package install` does not upload them. It
writes them to the `out/secrets` directory of its work directory, which it
names. Release the Space, which creates the namespace, and then apply them:

```bash
kubectl apply -f <work-dir>/out/secrets/
```

Until then Crossplane's pod waits before its init container, with
`FailedMount` events naming the missing Secrets, and an Argo CD sync waits
with it. Crossplane fills them in when it starts.

With the `aws` component, the ProviderConfig reads AWS credentials from the
key `credentials` of a Secret named `aws-credentials` in Crossplane's
namespace, in the AWS CLI's credentials file format. The package does not
create it: create it in the cluster, or from a secret store with an
ExternalSecret beside the package's Units.

## Update

```bash
tools/update crossplane
tools/test crossplane
```

`update.sh` needs `helm` on PATH.
