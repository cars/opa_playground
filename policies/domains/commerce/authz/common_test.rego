package company.domains.commerce.authz.tests

import rego.v1

test_commerce_reader_via_permission if {
	data.company.domains.commerce.authz.is_commerce_reader with input as {"user": {"permissions": ["commerce.read"]}}
}

test_not_commerce_writer_without_permission if {
	not data.company.domains.commerce.authz.is_commerce_writer with input as {"user": {"permissions": ["commerce.read"]}}
}

# `is_high_severity` reads data.company.domains.commerce.high_severity_actions.
test_pay_invoice_is_high_severity if {
	data.company.domains.commerce.authz.is_high_severity("pay_invoice")
}

test_read_order_is_not_high_severity if {
	not data.company.domains.commerce.authz.is_high_severity("read_order")
}

# `requires_mfa` reads data.company.domains.commerce.actions[action].requires_mfa.
test_pay_invoice_requires_mfa if {
	data.company.domains.commerce.authz.requires_mfa("pay_invoice")
}

test_read_order_does_not_require_mfa if {
	not data.company.domains.commerce.authz.requires_mfa("read_order")
}

# Hermetic: override just high_severity_actions to confirm the helper is
# fully data-driven (no hardcoded fallback).
test_empty_high_severity_reclassifies_pay_invoice if {
	not data.company.domains.commerce.authz.is_high_severity("pay_invoice") with data.company.domains.commerce.high_severity_actions as []
}
