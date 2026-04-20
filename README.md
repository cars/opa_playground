# OPA Microservices Sample Repo

This sample repo shows one way to organize policies for multiple microservices using:

- per-service bundles, composed server-side by the **OPA Control Plane** (OCP)
- shared platform and domain policy
- org-wide Stack policies
- service-owned entrypoints that compose shared decisions
- Kubernetes deployment examples for sidecar, centralized, and multi-bundle OPA patterns

## How bundles get built

In this repo, bundles are **not** built locally. OCP reads the declarative CRs
in `config.d/` (Source / Bundle / Stack) and composes bundle tarballs server-side,
then distributes them via the `distribution` target declared on each Bundle
(object storage, typically). See `config.d/README.md` for the CR relationships.

Local `make` targets exist only for authoring feedback (`test`, `fmt`, `lint`)
and a `build-local` smoke bundle for quick `opa eval` experimentation.

## Authoring layout: colocated vs external data

Every `.rego` file lives in `policies/`, organized by concern. `data.json` files
sit in one of two places depending on who owns the data and how often it changes:

- **Colocated** — `data.json` next to the `.rego` that reads it, when exactly
  one policy module consumes it:
  - `policies/services/<name>/data.json` — per-service role → action maps
  - `policies/platform/authn/data.json` — trusted issuers, JWKS URIs
  - `policies/platform/ops/data.json` — maintenance defaults, env metadata
  - `policies/domains/commerce/data.json` — action severity, MFA requirements
- **External** — `data/<category>/data.json`, when the data is cross-cutting
  or owned by a different team / update cadence than the policy that reads it:
  - `data/tenants/data.json` — tenant allowlist (tenancy team)
  - `data/blocklists/data.json` — user / service blocklists (security team)
  - `data/break-glass/data.json` — break-glass role allowlist (SRE team)

Rule of thumb: if exactly one module reads a subtree, colocate. If multiple
modules read it — or a different team owns its update cadence — make it external.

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

The final decision is always `{"allow": bool, "reason": string}`. Deny reasons
name the layer that rejected the request, which makes decision logs self-documenting.

## Repository layout

```text
policies/                   # authoring tree — .rego + colocated data.json
  services/
    orders/                 # svc-orders Source: api/, tests/, data.json
    billing/                # svc-billing Source: api/, tests/, data.json
  platform/
    authn/                  # platform-authn Source: *.rego + data.json
    authz/                  # platform-authz Source: *.rego (no data)
    ops/                    # platform-ops Source: *.rego + data.json
  domains/
    commerce/               # domain-commerce Source: authz/, data.json
  org/
    blocklists/             # org-blocklists Source: *.rego
    environment/            # org-env-guardrails Source: *.rego

data/                       # cross-cutting data Sources (no .rego)
  tenants/                  # data-tenants Source
  blocklists/               # data-blocklists Source
  break-glass/              # data-break-glass Source

config.d/
  sources/                  # Source CRs — each maps a name to a path + owner
  bundles/                  # Bundle CRs — compose Sources into deployables
  stacks/                   # Stack CRs — apply cross-cutting Sources to
                            # any Bundle matching a label selector

examples/
  input/                    # JSON inputs for eval/curl
  app/                      # Python client

deploy/kubernetes/
  sidecar/
  centralized/
  multi-bundle/
```

## Source / Bundle / Stack relationships

| Source | Path | Consumed by |
|---|---|---|
| `svc-orders` | `policies/services/orders` | Bundle `orders` |
| `svc-billing` | `policies/services/billing` | Bundle `billing` |
| `platform-authn` | `policies/platform/authn` | every service Bundle |
| `platform-authz` | `policies/platform/authz` | every service Bundle |
| `platform-ops` | `policies/platform/ops` | every service Bundle |
| `domain-commerce` | `policies/domains/commerce` | every commerce Bundle |
| `data-tenants` | `data/tenants` | every service Bundle |
| `org-blocklists` | `policies/org/blocklists` | Stack `global-authz` |
| `org-env-guardrails` | `policies/org/environment` | Stack `production-guardrails` |
| `data-blocklists` | `data/blocklists` | Stack `global-authz` |
| `data-break-glass` | `data/break-glass` | Stack `production-guardrails` |

Stacks attach to Bundles by label selector, so the org-wide Sources apply to
every Bundle with `labels.env: prod` without having to list them in each
Bundle's requirements.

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

Authoring-loop targets (no OCP tooling required — just `opa` + `regal`):

```bash
make test          # opa test across every Source dir
make fmt           # opa fmt -w policies
make lint          # regal lint policies
make build-local   # smoke bundle -> dist/local-smoke.tar.gz (NOT the OCP build)
```

`make test` passes each Source directory as its own positional arg to `opa test`
so each `data.json` loads at the bundle-data root — matching what OCP produces
when it composes a Bundle from its requirements.

## Building with OCP

Real bundles are built by the **OPA Control Plane** via its CLI, `opactl`.
The Makefile wraps the common commands:

```bash
make validate   # opactl validate config.d/          — CR schema check
make bundles    # opactl build -o dist/bundles/      — local-CI bundle build
make plan       # opactl plan --server $OCP_SERVER   — dry run against remote
make apply      # opactl apply --server $OCP_SERVER  — push CRs to OCP
```

`make bundles` is the CI-friendly target — it composes every `Bundle` CR
locally and drops one tarball per Bundle under `dist/bundles/`, failing fast
if the CR graph is inconsistent (missing Source, conflicting roots, etc.).

`make apply` pushes the declarative state in `config.d/` to a running OCP
instance. Point at the right server via env var:

```bash
make apply OCP_SERVER=https://ocp.prod.example.com
```

OCP then composes each Bundle and publishes to the `distribution` target
declared in the Bundle CR. Downstream OPAs pull from there.

> **Version caveat.** Exact `opactl` subcommands and flags have evolved
> across OCP releases. Run `opactl <cmd> --help` against your installed
> version and adjust the Makefile if any of `build` / `validate` / `plan` /
> `apply` differ.

### Writing tests

Two patterns coexist in `policies/**/tests/`:

- **Integration-style** — `with input as { ... }` only; the rule reads live
  data from the loaded Sources (`data.company.org.break_glass.allowed_roles`,
  etc.). Best for asserting end-to-end decisions and regressions tied to
  real config.
- **Hermetic** — `with data.<path> as <literal>` overrides just the sub-tree
  the rule reads. Best for exercising edge configurations (empty lists,
  stricter issuer allowlists, different severity maps) that aren't
  represented in real data. Use narrow overrides rather than
  `with data as data.fixtures.X`; the latter triggers OPA's dataflow
  recursion check across tests.

See `policies/org/environment/prod_guardrails_test.rego` for examples of
both patterns side by side.

## Try it

```bash
make build-local
opa eval -b dist/local-smoke.tar.gz \
  --input examples/input/orders-allow.json \
  "data.company.services.orders.entrypoints.api.decision"
```

Expected result: `{"allow": true, "reason": "orders policy allow"}`.

See [`examples/input/README.md`](examples/input/README.md) for a full matrix of
inputs — one per decision branch (blocked principal, production guardrail,
maintenance window, break-glass via SRE role, fall-through default deny, etc.) —
each paired with its expected decision.

## Kubernetes examples

These examples assume OCP has published the composed Bundle tarballs to the
`distribution` target declared on each Bundle CR. The K8s manifests configure
OPA instances to pull from that target.

### 1. Sidecar OPA per service

See `deploy/kubernetes/sidecar/`. Each microservice pod runs its own OPA
sidecar that pulls the Bundle for that service only; the app queries
`http://localhost:8181/v1/data/...`.

### 2. Centralized OPA deployment

See `deploy/kubernetes/centralized/`. One OPA Deployment loads every Bundle
(or a combined superset) and serves multiple services over cluster networking.

### 3. Multi-bundle OPA with explicit roots

See `deploy/kubernetes/multi-bundle/`. One OPA instance loads several
independent Bundles. Bundle roots come from OCP's composition of each Bundle's
Sources — each Bundle owns a non-overlapping slice of the `data` namespace.

## Notes

These manifests are examples for structure and wiring. Adjust:
- bundle URLs
- image names
- namespaces
- service accounts
- ingress and TLS settings
- auth between apps and centralized OPA
