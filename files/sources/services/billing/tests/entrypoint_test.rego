package company.services.billing.tests

import rego.v1

test_billing_pay_allowed if {
	decision := data.company.services.billing.entrypoints.api.decision with input as {
		"token": "abc",
		"environment": "prod",
		"operation": "write",
		"maintenance_mode": false,
		"action": "pay_invoice",
		"user": {
			"id": "bob",
			"roles": ["user"],
			"permissions": ["commerce.write"],
		},
		"request": {"headers": {}},
	}
	decision.allow
}
