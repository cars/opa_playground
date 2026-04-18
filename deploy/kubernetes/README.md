# Kubernetes deployment examples

This directory shows two deployment patterns.

## Sidecar pattern

`sidecar/orders-sidecar.yaml` and `sidecar/billing-sidecar.yaml`

- app and OPA run in the same pod
- app queries localhost
- each service gets its own bundle URL and decision path

## Centralized pattern

`centralized/opa-central.yaml`, `centralized/orders-app.yaml`, `centralized/billing-app.yaml`

- a shared OPA deployment runs in the cluster
- apps call the OPA Service
- apps query service-specific entrypoints

## Query examples

Orders:

```bash
curl -s http://localhost:8181/v1/data/company/services/orders/entrypoints/api/decision   -H 'Content-Type: application/json'   -d @examples/input/orders-allow.json
```

Billing:

```bash
curl -s http://localhost:8181/v1/data/company/services/billing/entrypoints/api/decision   -H 'Content-Type: application/json'   -d '{
    "token":"abc",
    "environment":"prod",
    "operation":"write",
    "maintenance_mode":false,
    "action":"pay_invoice",
    "user":{"id":"bob","roles":["user"],"permissions":["commerce.write"]},
    "request":{"headers":{}}
  }'
```


## True multi-bundle pattern with roots

`multi-bundle/opa-config.yaml` and `multi-bundle/opa-multibundle.yaml`

- one OPA instance loads multiple independent bundles
- each bundle declares `.manifest.roots`
- service bundles import shared policy/data from platform, org, and domain roots
- good for demonstrating real root ownership boundaries
