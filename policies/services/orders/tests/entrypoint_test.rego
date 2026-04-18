package company.services.orders.tests

import rego.v1

test_orders_read_allowed if {
	decision := data.company.services.orders.entrypoints.api.decision with input as {
		"token": "abc",
		"environment": "prod",
		"operation": "read",
		"maintenance_mode": false,
		"tenant": "tenant-a",
		"action": "read_order",
		"user": {
			"id": "alice",
			"roles": ["user"],
			"permissions": ["commerce.read"],
		},
		"request": {"headers": {}},
	}
	decision.allow
}

test_orders_blocked_user_denied if {
	decision := data.company.services.orders.entrypoints.api.decision with input as {
		"token": "abc",
		"environment": "prod",
		"operation": "read",
		"maintenance_mode": false,
		"tenant": "tenant-a",
		"action": "read_order",
		"user": {
			"id": "suspended-user",
			"roles": ["user"],
			"permissions": ["commerce.read"],
		},
		"request": {"headers": {}},
	}
	not decision.allow
	decision.reason == "blocked principal"
}

test_orders_default_deny if {
	decision := data.company.services.orders.entrypoints.api.decision with input as {}
	not decision.allow
	decision.reason == "default deny"
}
