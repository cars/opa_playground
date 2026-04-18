# True multi-bundle OPA example with roots

This example shows **independent bundles** loaded into a single OPA instance.

Each bundle owns a non-overlapping root:

- `platform-core` → `company/platform`
- `domain-commerce` → `company/domains/commerce`
- `org-guardrails` → `company/org`
- `orders-service` → `company/services/orders`
- `billing-service` → `company/services/billing`

OPA loads all of them using one configuration file under `services` and `bundles`.

## Why roots matter

When OPA loads policy and data from multiple sources, each bundle should declare `.manifest.roots` so it only owns a subset of the `data` namespace. Policy packages and data documents in that bundle must stay under those roots.

In this repo, policy *source* lives in `policies/` (organized by concern) and bundle *definitions* — manifest + per-bundle data — live in `bundles/`. A build step merges the two. See the top-level `README.md` section "Authoring vs packaging" for the full picture.

## Example decision paths

- `data.company.services.orders.entrypoints.api.decision`
- `data.company.services.billing.entrypoints.api.decision`

## Building bundles

From the repo root, use the provided Makefile targets:

```bash
# Monolithic: a single bundle containing every policy + merged data.
# Suitable for the centralized deployment pattern.
make build           # -> dist/all-policies.tar.gz

# Per-service, partial-eval-optimized bundles (one per service entrypoint).
# Each bundle inlines only the policies reachable from its entrypoint.
# Suitable for the sidecar deployment pattern.
make build-services  # -> dist/orders-service.tar.gz, dist/billing-service.tar.gz
```

The per-service build uses `opa build -O 1 -e <entrypoint>` so each tarball is self-contained and can be served to a single OPA sidecar without the others.

> **Note on the "true multi-bundle" ideal.** Shipping each `bundles/<name>` as a standalone tarball (`opa build -b bundles/<name>`) does not work with this repo's cross-bundle imports: `opa build` type-checks function references and fails when callees live in another bundle's source tree. In production you either (a) ship one monolithic bundle per OPA, (b) use partial evaluation per entrypoint as shown above, or (c) split shared helpers into bundles whose callers do *not* reference them by name (e.g., pure data bundles). The per-bundle `.manifest` files in `bundles/` still document the intended root ownership for operators reading them.

## Run locally

```bash
opa run -s --config-file deploy/kubernetes/multi-bundle/opa-config.yaml
```

## Notes

This is the "true multi-bundle" pattern, but central bundle aggregation is usually simpler. With multiple independent bundles there is no guaranteed load order, and conflicting roots across bundles can put OPA into an error state. Use status and health checks in production.
