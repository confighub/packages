# external-secrets

The [External Secrets Operator](https://external-secrets.io) as an installer
package, from its Helm chart. The chart version it installs is the `version`
in [`upstream.yaml`](upstream.yaml).

```bash
cub package install external-secrets --space external-secrets-base --namespace external-secrets
```

The operator reads secrets from a store outside the cluster, such as AWS
Secrets Manager or Parameter Store, and writes them as Kubernetes Secrets,
as `ExternalSecret` resources describe.

## Upstream

The `external-secrets` chart from `https://charts.external-secrets.io`
(Apache-2.0), rendered by `update.sh` with `helm template` and
[`values.yaml`](values.yaml): the CRDs as `bases/default/upstream/crds.yaml`,
and everything else as `bases/no-crds/upstream/external-secrets.yaml`.
The values turn the controller's probes on and set resources. Everything else
is the chart's default.

## Bases

| name | installs |
| --- | --- |
| `default` | The controller, the webhook and the certificate controller, their RBAC, the webhook's Service, Secret and ValidatingWebhookConfigurations, the CRDs and the Namespace. |
| `no-crds` | The same without the CRDs, for a cluster whose External Secrets CRDs are installed and upgraded some other way. They must be those of the chart version this package installs. |

No inputs.

## Components

| name | adds |
| --- | --- |
| `pod-security` | Pod Security labels on the Namespace, enforcing the restricted Pod Security Standard, which the operator's pods meet. |
| `network-policies` | NetworkPolicies that deny ingress to the namespace's pods except on 10250, where the API server calls the webhook. |

No component is installed by default: the base is the chart with the changes
below and nothing that restricts the namespace. Without `pod-security`,
ConfigHub's guardrail `namespace-has-pod-security` reports the Namespace;
without `network-policies`, the guardrails `netpol-default-deny` and
`netpol-ingress-coverage` report the namespace and its Deployments. Select
both:

```bash
cub package install external-secrets --space external-secrets-base --namespace external-secrets \
  --select pod-security --select network-policies
```

Or leave them out and set the labels and policies some other way, such as a
function run over every Namespace in ConfigHub or a policy on the cluster.

The exception `netpol-no-allow-all-ingress` on the `allow-webhook` policy
records why 10250 is open to any source: the API server calls it from
addresses a policy cannot name, such as a managed control plane's. The
metrics ports are closed; a cluster that scrapes them adds a policy for its
scraper.

## What the package leaves to you

- **Access to the secret store.** The controller runs as the ServiceAccount
  `external-secrets` in the install namespace. On EKS, give it an IAM role
  with EKS Pod Identity or IRSA; the package has no annotation or credentials
  for either.
- **SecretStores and ExternalSecrets.** They belong with the software that
  needs the secrets.

## The webhook's certificate

The chart creates the Secret `external-secrets-webhook` with no values. The
certificate controller writes the webhook's serving certificate into it on
the cluster, and the CA into the two ValidatingWebhookConfigurations and the
CRDs. The Secret is in the package, and in the Space, without values, and no
value is ever uploaded.

## What the package changes

The chart runs the three containers as a non-root user with a
`RuntimeDefault` seccomp profile, every capability dropped and a read-only
root filesystem. With both components the render passes ConfigHub's
guardrails. The base makes these changes:

- The controller has liveness and readiness probes, as the webhook and the
  certificate controller have readiness probes by default.
- Each container requests CPU, memory and ephemeral storage and is limited
  in each, with memory limited to what is requested.
- Each container falls back to its log for a termination message.
- The exceptions `rbac-secrets-access` and `rbac-secrets-cluster-wide` on
  the two ClusterRoles that read Secrets record why: writing Secrets in any
  namespace is what the controller is for, and the certificate controller
  keeps the webhook's certificate in one.
- The exception `service-account-token` on the webhook records why it mounts
  a token no role is bound to: it does not start without one.

Each CRD carries the annotation `argocd.argoproj.io/sync-options:
ServerSideApply=true`. Two of them are larger than an annotation may be, so
Argo CD cannot apply them client-side.

One replica of each runs, as the chart installs. While the controller is
down, Secrets are not refreshed; while the webhook is down, the API server
refuses changes to ExternalSecrets and SecretStores. Secrets already written
stay.

## Update

```bash
tools/update external-secrets
tools/test external-secrets
```

`update.sh` needs `helm` on PATH.
