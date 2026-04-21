# OCP declarative configuration

These YAML files are the declarative inputs to the OPA Control Plane (OCP).
OCP reads them, composes Bundle tarballs from the referenced Sources, and
distributes them to the target declared on each Bundle.

## CR kinds

- **`Source`** (`sources/*.yaml`) — a named pointer to a directory of
  policy and/or data. The `path` is relative to the repo root. Sources
  do not declare roots or produce bundles on their own; they are
  ingredients.
- **`Bundle`** (`bundles/*.yaml`) — a deployable unit. `requirements`
  lists the Sources that compose it. `labels` let Stacks attach to it.
  `distribution` names where OCP pushes the built tarball.
- **`Stack`** (`stacks/*.yaml`) — a cross-cutting policy overlay that
  attaches to every Bundle matching `selector.matchLabels`. Stack
  `requirements` are merged into each matched Bundle at build time
  without having to edit each Bundle CR.

## Which Source gets which kind of content

Two structural rules decide where a `data.json` lives, which in turn
decides whether it belongs inside a policy Source or its own data
Source:

- **Colocated data** — `data.json` lives next to the `.rego` file that
  reads it, inside the policy Source. Used when exactly one module
  consumes the data (service role maps, action severity metadata,
  trusted issuer list for JWT validation).
- **External data** — `data.json` lives in its own `data/<category>/`
  tree and is exposed as a dedicated data Source (`data-tenants`,
  `data-blocklists`, `data-break-glass`). Used when data is read by
  multiple Sources, or is updated on a different cadence than policy
  code (security-managed blocklists, SRE-managed break-glass roles,
  tenancy-managed allowlists).

## Source-to-consumer map

```
svc-orders ─────────────────┐
                            ├── Bundle: orders
platform-authn ─────┐       │
platform-authz ─────┤       │
platform-ops ───────┼───────┤
domain-commerce ────┤       │
data-tenants ───────┘       │
                            │
svc-billing ────────────────┤── Bundle: billing
                            │   (same shared requirements as orders)
                            │
org-blocklists ──────┐      │
data-blocklists ─────┴──────┤── Stack: global-authz
                            │   (attaches to every Bundle where env=prod)
                            │
org-env-guardrails ───┐     │
data-break-glass ─────┴─────┴── Stack: production-guardrails
                                (attaches to every Bundle where env=prod)
```

## Adding a new Source

1. Put the files somewhere under `policies/` (if the Source is
   primarily policy) or `data/` (if it is primarily data).
2. Add `config.d/sources/<name>.yaml` with the `path`, `type: filesystem`,
   and an `owners` entry so OCP knows who to page on build failures.
3. Add `- source: <name>` to the `requirements:` of every Bundle that
   needs it, OR to the Stack that should apply it broadly.

## Adding a new Bundle

1. Choose the Sources it needs and write `config.d/bundles/<name>.yaml`.
2. Set `spec.labels` so existing Stacks (e.g. `env: prod`) match it.
3. Point `spec.distribution` at the storage location OCP should publish
   to; downstream OPAs will pull from there.
