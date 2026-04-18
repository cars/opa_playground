import json
import os
import requests

OPA_URL = os.environ["OPA_URL"]
OPA_DECISION_PATH = os.environ["OPA_DECISION_PATH"]

payload = {
    "token": "abc",
    "environment": "prod",
    "operation": "read",
    "maintenance_mode": False,
    "tenant": "tenant-a",
    "action": "read_order",
    "user": {
        "id": "alice",
        "roles": ["user"],
        "permissions": ["commerce.read"],
    },
    "request": {
        "headers": {}
    }
}

resp = requests.post(f"{OPA_URL}{OPA_DECISION_PATH}", json={"input": payload}, timeout=2)
resp.raise_for_status()
decision = resp.json()["result"]

if not decision["allow"]:
    raise PermissionError(decision["reason"])

print(json.dumps(decision, indent=2))
