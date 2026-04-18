package company.org.environment.prod_guardrails.tests

import rego.v1

test_no_break_glass_no_deny if {
	not data.company.org.environment.prod_guardrails.deny with input as {
		"environment": "prod",
		"user": {"roles": ["user"]},
		"request": {"headers": {}},
	}
}

# Admin is in allowed_roles (from bundles/org-guardrails/data.json) → break-glass permitted.
test_break_glass_admin_allowed if {
	not data.company.org.environment.prod_guardrails.deny with input as {
		"environment": "prod",
		"user": {"roles": ["admin"]},
		"request": {"headers": {"x-break-glass": "true"}},
	}
}

# SRE role is also in allowed_roles → break-glass permitted (new data-driven case).
test_break_glass_sre_allowed if {
	not data.company.org.environment.prod_guardrails.deny with input as {
		"environment": "prod",
		"user": {"roles": ["sre"]},
		"request": {"headers": {"x-break-glass": "true"}},
	}
}

# Regular user is NOT in allowed_roles → break-glass rejected.
test_break_glass_user_denied if {
	data.company.org.environment.prod_guardrails.deny with input as {
		"environment": "prod",
		"user": {"roles": ["user"]},
		"request": {"headers": {"x-break-glass": "true"}},
	}
}

# Hermetic tests: override just the sub-tree the rule reads. Keeps tests
# independent of bundle data and safe from the `with data as data.X`
# recursion that OPA's dataflow analyzer flags when tests cross-reference.

# allowed_roles = [] → even admin is denied.
test_locked_down_denies_admin if {
	data.company.org.environment.prod_guardrails.deny with data.company.org.break_glass.allowed_roles as []
		with input as {
			"environment": "prod",
			"user": {"roles": ["admin", "sre"]},
			"request": {"headers": {"x-break-glass": "true"}},
		}
}

# allowed_roles includes "user" → regular user is permitted.
test_permissive_allows_user if {
	not data.company.org.environment.prod_guardrails.deny with data.company.org.break_glass.allowed_roles as ["user", "admin", "sre"]
		with input as {
			"environment": "prod",
			"user": {"roles": ["user"]},
			"request": {"headers": {"x-break-glass": "true"}},
		}
}
