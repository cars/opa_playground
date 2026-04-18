# OPA Microservices Sample Repo

This sample repo shows one way to organize policies for multiple microservices using:

- per-service bundles
- shared platform and domain policy
- org-wide stack policies
- service-owned entrypoints that compose shared decisions
- Kubernetes deployment examples for both sidecar and centralized OPA patterns

## Repository layout

```text
config.d/
  bundles/
    orders.yaml
    billing.yaml
  stacks/
    global-authz.yaml
    production-guardrails.yaml

files/
  sources/
    services/
    domains/
    platform/
    org/

examples/
  input/

deploy/
  kubernetes/
    sidecar/
    centralized/
```

## Package conventions

- `company.services.*` for service-owned policy
- `company.domains.*` for reusable domain rules
- `company.platform.*` for shared authn/authz/ops helpers
- `company.org.*` for organization-wide controls

## Example query paths

Orders API final decision:

```text
data.company.services.orders.entrypoints.api.decision
```

Billing API final decision:

```text
data.company.services.billing.entrypoints.api.decision
```

## Local development

Run tests:

```bash
opa test files/sources/... -v
```

Format policies:

```bash
opa fmt -w files/sources
```

Lint policies if Regal is installed:

```bash
regal lint files/sources
```

## Kubernetes examples

### 1. Sidecar OPA per service

See `deploy/kubernetes/sidecar/`.

Pattern:
- each microservice pod runs its own OPA sidecar
- OPA serves the bundle for that service only
- the app queries `http://localhost:8181/v1/data/...`

Best when:
- you want strong service isolation
- each service has a distinct policy bundle
- you want simple local network access from app to OPA

### 2. Centralized OPA deployment

See `deploy/kubernetes/centralized/`.

Pattern:
- one OPA Deployment serves multiple services
- services call the shared OPA Service over cluster networking
- different entrypoints are queried per service

Best when:
- you want fewer OPA instances
- you can tolerate shared-policy runtime scaling
- policy query latency over the network is acceptable


### 3. True multi-bundle OPA with explicit roots

See `deploy/kubernetes/multi-bundle/` and `bundles-src/`.

Pattern:
- one OPA instance loads several independent bundles
- each bundle owns a non-overlapping root declared in `.manifest`
- service entrypoints import data and policy from the other loaded roots

Best when:
- you truly need independent bundle lifecycles
- platform, org, and service policy are published separately
- you are willing to manage bundle root boundaries and status monitoring

## Notes

These manifests are examples for structure and wiring. Adjust:
- bundle URLs
- image names
- namespaces
- service accounts
- ingress and TLS settings
- auth between apps and centralized OPA
