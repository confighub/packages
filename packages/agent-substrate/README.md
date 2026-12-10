# agent-substrate

[Agent Substrate](https://github.com/agent-substrate/substrate), a runtime for
sandboxed agents on Kubernetes, as an installer package. The Substrate release
it installs is the `version` in [`upstream.yaml`](upstream.yaml).

```bash
cub package install agent-substrate --space agent-substrate --namespace ate-system \
  --input service_account_issuer=<issuer> --input snapshot_location=s3://<bucket>/
```

It installs the control plane. The signing keys, a snapshot bucket and the
worker pools that run actors are yours to add: see [Keys](#keys) and
[After the install](#after-the-install).

## Upstream

The install manifests of
[agent-substrate/substrate](https://github.com/agent-substrate/substrate)
(Apache-2.0) at the release's tag: `manifests/ate-install`,
`manifests/egress-credential-injection` and the role script
`pkg/postgressetup/setup.sql`, as `bases/default/upstream/`.

Upstream installs with its own tool, `ate-setup`, which builds the images,
appends arguments to the manifests, writes three ConfigMaps and generates
keys. This package does the first three itself:

- `update.sh` replaces upstream's image placeholders with the images each
  release publishes to `ghcr.io/agent-substrate/substrate`, and wraps the role
  script in a ConfigMap.
- The base adds the arguments and the ConfigMaps (`configmaps.yaml`).

At v1.0.1 the base renders the same objects `ate-setup` applies with
`--sandbox-classes=gvisor`, with these differences: the bundled PostgreSQL
runs the role script when it first starts on an empty volume, where
`ate-setup` runs it by exec into the pod; its connection strings, which hold
no password, are in the ConfigMap `ate-api-server-envvars`; and the
ClusterTrustBundles are left to the certificate controller, which writes them.

## Bases

| name | installs |
| --- | --- |
| `default` | ate-api-server, ate-idp-server, ate-controller, the atelet DaemonSet, the ingress router and egress gateway, the Kubernetes Secrets credential provider, the pod certificate controller, the bundled PostgreSQL, the gVisor SandboxConfig, the CRDs, RBAC and NetworkPolicies. |

Not installed: the microVM sandbox class (its guest assets have to be staged
in a bucket first), upstream's GKE `PodMonitoring`, and the telemetry stack
its kind install adds.

## Components

| name | what it does |
| --- | --- |
| `aws` | Snapshots in S3 and the image credential provider of the EKS optimized Amazon Linux 2023 AMI. Upstream's manifests are written for GCS and GKE's node paths. |
| `external-secrets` | The seven key Secrets as ExternalSecrets. |

## Inputs

| name | default | meaning |
| --- | --- | --- |
| `service_account_issuer` | `https://kubernetes.default.svc.cluster.local` | The issuer of the cluster's ServiceAccount tokens, which ate-api-server accepts as logins: `kubectl get --raw /.well-known/openid-configuration \| jq -r .issuer`. |
| `snapshot_location` | none | Where actor snapshots are stored, `s3://BUCKET/` or `gs://BUCKET/`. ate-api-server does not start without one. |
| `ingress_allowed_spiffe_ids` | none | The clients the ingress router lets reach actors, comma-separated. A pod's is `spiffe://cluster.local/ns/<namespace>/sa/<service account>`. |
| `aws_region` | `us-east-1` | Region of the snapshot bucket (`aws`). |
| `secret_store_name`, `secret_store_kind` | `agent-substrate`, `ClusterSecretStore` | The secret store the keys are read from (`external-secrets`). |
| `secret_key_prefix` | `/agent-substrate` | Each key is read from `<prefix>/<namespace>/<secret name>` (`external-secrets`). |

## Namespace

Install into `ate-system`. Upstream's manifests name `ate-system` and
`podcertificate-controller-system` in Service addresses, certificates and
arguments, and the package rewrites neither.

atelet mounts host paths and runs as root, so `ate-system` cannot enforce the
baseline or restricted Pod Security Standards. Worker pods need a namespace
that allows privileged pods too.

## Hardening

`bases/default/hardening.yaml` adds what upstream's manifests leave out: the
`RuntimeDefault` seccomp profile on every workload but atelet, a read-only
root filesystem on every container but atelet's, and the restricted Pod
Security Standard on `podcertificate-controller-system`.

The bundled PostgreSQL still starts as root, with five capabilities, and
steps down to its own user. Its TLS key is a pod certificate, which the
kubelet writes as a group-readable file owned by the pod's user, and
PostgreSQL accepts a group-readable key only when root owns it.

## Keys

Substrate signs with six keys, which `ate-setup` generates on the cluster.
The package holds none, and the pods that mount them do not start until the
Secrets exist:

| Secret | namespace | made with |
| --- | --- | --- |
| `actor-id-ca-pool` | `ate-system` | `kubectl ate admin make-ca-pool --ca-id 1` |
| `egress-mitm-ca-pool` | `ate-system` | `kubectl ate admin make-ca-pool --ca-id 1` |
| `actor-id-jwt-pool` | `ate-system` | `kubectl ate admin make-jwt-pool` |
| `service-dns-ca-pool` | `podcertificate-controller-system` | `kubectl ate admin make-ca-pool --ca-id 1` |
| `pod-identity-ca-pool` | `podcertificate-controller-system` | `kubectl ate admin make-ca-pool --ca-id 1` |
| `postgres-ca-pool` | `podcertificate-controller-system` | `kubectl ate admin make-ca-pool --ca-id 1` |

Each command takes `--name` and `--secret-namespace` and writes the Secret to
the cluster of the current context. A seventh Secret, `actor-id-ca-certs` in
`ate-system`, holds only the certificate of `actor-id-ca-pool`, under the key
`ca.crt`.

The CA certificates are valid for one year from when they are made.

With the `external-secrets` component the Secrets come from a secret store
instead. Store each as one JSON object of the Secret's keys with base64
values, which is the Secret's `data`:

```bash
kubectl get secret actor-id-ca-pool -n ate-system -o json | jq -c .data
```

## After the install

- Give the `ate-api-server` and `atelet` ServiceAccounts access to the
  snapshot bucket. Their `objectstore-plugin` sidecars move the snapshots.
- Create a `WorkerPool` for each kind of node actors run on, with the
  `ateworker-gvisor` image of the same release. atelet runs on every node
  unless you give its DaemonSet a node affinity.
- To reach actors with `kubectl ate proxy`, add
  `spiffe://cluster.local/ns/ate-system/sa/atenet-client` to
  `ingress_allowed_spiffe_ids`. Anyone who may request pod certificates for
  that ServiceAccount can then reach every actor.
- With Argo CD, give the Application the annotation
  `argocd.argoproj.io/compare-options: ServerSideDiff=true`. Argo CD's own
  diff does not know the `podCertificate` volume source the workloads use
  and fails the comparison.
- `ate-api-server` and `ate-idp-server` run two replicas with nothing that
  keeps them on different nodes, and PostgreSQL runs one. Losing the node
  they share stops the control plane until they are back.
- The bundled PostgreSQL asks for a 500Gi volume from the default
  StorageClass and requests 2 CPUs. Change both before the first release if
  the cluster is small.

## Update

`tools/update agent-substrate` moves the package to the newest upstream release.
`test.sh` fails when the role script reads a setting `update.sh` does not
give it. Arguments `ate-setup` starts to append in a newer release are not
detected: compare a render with what `ate-setup deploy ate-system
--image-repo ghcr.io/agent-substrate/substrate --image-tag <version>
--sandbox-classes=gvisor` applies to a scratch cluster.
