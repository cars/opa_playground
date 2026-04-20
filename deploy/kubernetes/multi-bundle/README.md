# Multi-bundle OPA with explicit roots

This example shows **independent bundles** loaded into a single OPA instance,
each owning a non-overlapping slice of the `data` namespace.

## How bundles are produced

In this repo, bundles are built by **OCP**, not by a local `opa build` step.
Each Bundle CR in `config.d/bundles/*.yaml` declares:

- the `Source`s it needs (via `spec.requirements`)
- the root(s) it should own — derived by OCP from the package paths of the
  `.rego` files and the top-level keys of the `data.json` files in its
  composed source set
- where OCP should publish the compiled tarball (via `spec.distribution`)

Stacks layer on top: `global-authz` and `production-guardrails` add
`org-blocklists` + `data-blocklists` and `org-env-guardrails` +
`data-break-glass` to every Bundle labeled `env: prod`.

So the Bundle → root mapping for this sample is:

- `platform-core` → `company.platform` (composed from `platform-authn`,
  `platform-authz`, `platform-ops` Sources if built as a standalone Bundle)
- `domain-commerce` → `company.domains.commerce`
- `org-guardrails` → `company.org` (blocklists + environment + the three
  `data-*` Sources; the existing sample composes these via Stacks rather
  than a single Bundle)
- `orders` → `company.services.orders` plus required platform/domain/data
  roots
- `billing` → `company.services.billing` plus required platform/domain/data
  roots

## Example decision paths

- `data.company.services.orders.entrypoints.api.decision`
- `data.company.services.billing.entrypoints.api.decision`

## Run locally

Each OPA instance pulls its Bundles from the distribution target declared on
the corresponding Bundle CR. For local experimentation:

```bash
opa run -s --config-file deploy/kubernetes/multi-bundle/opa-config.yaml
```

Point `opa-config.yaml` at whatever the OCP deployment in your environment
serves, or at local file URLs for testing.

## Why roots matter

When OPA loads policy and data from multiple Bundles simultaneously, each
Bundle must own a non-overlapping slice of `data`. OCP derives the roots
from the packages and top-level data keys in the Bundle's composed Sources
— you do not hand-write `.manifest` files in the authoring tree. The
`company.services.*` / `company.platform.*` / `company.domains.*` /
`company.org.*` namespace convention is what keeps roots non-overlapping.

## Notes

Multi-bundle is the "true" pattern but central bundle aggregation is usually
simpler to operate. With multiple independent Bundles there is no guaranteed
load order, and conflicting roots across Bundles will put OPA into an error
state. Rely on OCP's status reporting and OPA's `/health` endpoint in
production.
