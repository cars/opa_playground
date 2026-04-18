# OPA Microservices Sample Repo

This sample repo shows one way to organize policies for multiple microservices using:

- per-service bundles
- shared platform and domain policy
- org-wide stack policies
- service-owned entrypoints that compose shared decisions
- Kubernetes deployment examples for sidecar, centralized, and multi-bundle OPA patterns

## Authoring vs packaging

Two directories, two purposes — the split is the core structural idea of this repo:

- **`policies/`** — the **authoring tree**. One place where every `.rego` file lives, organized by *concern*:
  - `services/<name>/api/` — service-owned entrypoints and local rules
  - `platform/authn/`, `platform/authz/`, `platform/ops/` — shared helpers
  - `domains/<name>/authz/` — reusable domain rules
  - `org/blocklists/`, `org/environment/` — org-wide guardrails
  - `services/<name>/tests/` — tests colocated with the service they cover
- **`bundles/`** — the **packaging definitions**. One directory per deployable bundle, each containing only:
  - `.manifest` — the bundle's revision and the `roots` of the `data` namespace it owns
  - `data.json` — bundle-scoped data (blocklists, permission maps, allowed tenants, etc.)

Bundles contain **no `.rego`**. The build step (`make build` / `make build-services`) combines `policies/` with each `bundles/<name>/` to produce shippable tarballs in `dist/`.

## Decision flow

Each service entrypoint composes shared policies in a deny-first chain:

```mermaid
flowchart TD
    I[input] --> E[service entrypoint<br/>company.services.&lt;svc&gt;.entrypoints.api.decision]
    E --> O{org blocklist?<br/>principals.deny}
    O -->|yes| DO[deny: blocked principal]
    O -->|no| P{prod guardrail?<br/>prod_guardrails.deny}
    P -->|yes| DP[deny: production guardrail]
    P -->|no| M{maintenance window?<br/>maintenance.deny}
    M -->|yes| DM[deny: maintenance window]
    M -->|no| L{service local rule?<br/>local.allow}
    L -->|yes| A[allow: &lt;svc&gt; policy allow]
    L -->|no| DD[default deny]
```

The final decision is always `{"allow": bool, "reason": string}`. Deny reasons name the layer that rejected the request, which makes decision logs self-documenting.

## Repository layout

```text
policies/                   # authoring tree (by concern)
  services/
    orders/api/
    orders/tests/
    billing/api/
    billing/tests/
  platform/
    authn/
    authz/
    ops/
  domains/commerce/authz/
  org/
    blocklists/
    environment/

bundles/                    # packaging definitions (one dir per bundle)
  platform-core/            # .manifest + data.json
  domain-commerce/
  org-guardrails/
  orders-service/
  billing-service/

config.d/
  bundles/                  # policy-distribution metadata (Bundle CRs)
  stacks/                   # org-wide Stack CRs

examples/
  input/                    # JSON inputs for eval/curl
  app/                      # Python client

deploy/kubernetes/
  sidecar/
  centralized/
  multi-bundle/
```

## Package conventions

- `company.services.*` for service-owned policy
- `company.domains.*` for reusable domain rules
- `company.platform.*` for shared authn/authz/ops helpers
- `company.org.*` for organization-wide controls

Each bundle's `.manifest` declares the root it owns, so packages stay in exactly one bundle at runtime.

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

```bash
make test    # opa test policies + each bundle dir
make fmt     # opa fmt -w policies
make lint    # regal lint policies
make build   # monolithic bundle -> dist/all-policies.tar.gz
make build-services   # per-service bundles -> dist/<svc>-service.tar.gz
```

`make test` loads each `bundles/<name>/` dir alongside `policies/` so bundle `data.json` values (e.g., `data.company.org.tenants.allowed`) are visible to tests just as they would be at runtime.

### Writing tests

Two patterns coexist in `policies/**/tests/`:

- **Integration-style** — `with input as { ... }` only; the rule reads live
  bundle data (`data.company.org.break_glass.allowed_roles`, etc.). Best for
  asserting end-to-end decisions and regressions tied to real config.
- **Hermetic** — `with data.<path> as <literal>` overrides just the sub-tree
  the rule reads. Best for exercising edge configurations (empty lists,
  stricter issuer allowlists, different severity maps) that aren't
  represented in bundle data. Use narrow overrides rather than
  `with data as data.fixtures.X`; the latter triggers OPA's dataflow
  recursion check across tests.

See `policies/org/environment/prod_guardrails_test.rego` for examples of
both patterns side by side.

## Try it

```bash
make build
opa eval -b dist/all-policies.tar.gz \
  --input examples/input/orders-allow.json \
  "data.company.services.orders.entrypoints.api.decision"
```

Expected result: `{"allow": true, "reason": "orders policy allow"}`.

See [`examples/input/README.md`](examples/input/README.md) for a full matrix of
inputs — one per decision branch (blocked principal, production guardrail,
maintenance window, break-glass via SRE role, fall-through default deny, etc.) —
each paired with its expected decision.

## Kubernetes examples

### 1. Sidecar OPA per service

See `deploy/kubernetes/sidecar/`.

Pattern:
- each microservice pod runs its own OPA sidecar
- OPA serves the bundle for that service only (produced by `make build-services`)
- the app queries `http://localhost:8181/v1/data/...`

Best when:
- you want strong service isolation
- each service has a distinct policy bundle
- you want simple local network access from app to OPA

### 2. Centralized OPA deployment

See `deploy/kubernetes/centralized/`.

Pattern:
- one OPA Deployment serves multiple services (loads `all-policies.tar.gz` or equivalent)
- services call the shared OPA Service over cluster networking
- different entrypoints are queried per service

Best when:
- you want fewer OPA instances
- you can tolerate shared-policy runtime scaling
- policy query latency over the network is acceptable

### 3. Multi-bundle OPA with explicit roots

See `deploy/kubernetes/multi-bundle/` for the full discussion. One OPA instance loads several independent bundles, each owning a non-overlapping root declared in `.manifest`.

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
