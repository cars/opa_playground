# Example inputs

One JSON file per decision branch. Each input feeds a service entrypoint and
exercises exactly one layer of the deny-first composition (see the diagram in
the top-level README).

## Decision matrix

| Input | Service | `allow` | `reason` | Branch exercised |
|---|---|---|---|---|
| `orders-allow.json` | orders | `true` | `orders policy allow` | happy path — tenant-a, commerce reader |
| `orders-blocked-user.json` | orders | `false` | `blocked principal` | `org.blocklists.principals.deny` — user on `blocklists.users` |
| `orders-break-glass-denied.json` | orders | `false` | `production guardrail` | `org.environment.prod_guardrails.deny` — break-glass header, role not in `break_glass.allowed_roles` |
| `orders-break-glass-sre.json` | orders | `true` | `orders policy allow` | same request as above but user has `sre` role (allowed via `data.company.org.break_glass.allowed_roles`) |
| `orders-maintenance.json` | orders | `false` | `maintenance window` | `platform.ops.maintenance.deny` — prod + write + `maintenance_mode: true` |
| `orders-wrong-tenant.json` | orders | `false` | `default deny` | fall-through — `tenant-c` not in `data.company.org.tenants.allowed`, so `local.allow` fails |
| `billing-pay-allow.json` | billing | `true` | `billing policy allow` | happy path — tenant-a, commerce writer, `pay_invoice` |
| `billing-missing-permission.json` | billing | `false` | `default deny` | fall-through — user has `commerce.read` but `pay_invoice` needs `commerce.write` |

## Running them

From the repo root, after `make build-local`:

```bash
opa eval -b dist/local-smoke.tar.gz \
  --input examples/input/orders-allow.json \
  "data.company.services.orders.entrypoints.api.decision"
```

Or against the source tree directly (no build step) — pass each Source dir
as its own positional arg so each `data.json` loads at the bundle-data root:

```bash
opa eval \
  policies/services/orders policies/services/billing \
  policies/platform/authn policies/platform/authz policies/platform/ops \
  policies/domains/commerce \
  policies/org/blocklists policies/org/environment \
  data/tenants data/blocklists data/break-glass \
  --input examples/input/orders-blocked-user.json \
  "data.company.services.orders.entrypoints.api.decision"
```

Entrypoint paths:

- orders: `data.company.services.orders.entrypoints.api.decision`
- billing: `data.company.services.billing.entrypoints.api.decision`

## Sweep all inputs

```bash
for f in examples/input/*.json; do
  name=$(basename "$f" .json)
  case "$name" in
    orders-*)  path="data.company.services.orders.entrypoints.api.decision" ;;
    billing-*) path="data.company.services.billing.entrypoints.api.decision" ;;
  esac
  printf "%-40s " "$name"
  opa eval -b dist/local-smoke.tar.gz --input "$f" "$path" \
    --format=pretty 2>/dev/null | head -3 | tail -2 | tr -d '\n'
  echo
done
```
