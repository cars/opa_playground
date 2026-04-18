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

## Example decision paths

- `data.company.services.orders.entrypoints.api.decision`
- `data.company.services.billing.entrypoints.api.decision`

## Build example

```bash
opa build -b bundles-src/platform-core -o dist/platform-core.tar.gz
opa build -b bundles-src/domain-commerce -o dist/domain-commerce.tar.gz
opa build -b bundles-src/org-guardrails -o dist/org-guardrails.tar.gz
opa build -b bundles-src/orders-service -o dist/orders-service.tar.gz
opa build -b bundles-src/billing-service -o dist/billing-service.tar.gz
```

## Run locally

```bash
opa run -s --config-file deploy/kubernetes/multi-bundle/opa-config.yaml
```

## Notes

This is the "true multi-bundle" pattern, but central bundle aggregation is usually simpler. With multiple independent bundles there is no guaranteed load order, and conflicting roots across bundles can put OPA into an error state. Use status and health checks in production.
