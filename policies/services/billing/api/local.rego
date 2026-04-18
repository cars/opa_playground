package company.services.billing.local

import data.company.domains.commerce.authz
import data.company.platform.authn.jwt
import rego.v1

default allow := false

allow if {
	jwt.valid
	input.tenant in data.company.org.tenants.allowed
	input.action == "read_invoice"
	authz.is_commerce_reader
}

allow if {
	jwt.valid
	input.tenant in data.company.org.tenants.allowed
	input.action == "pay_invoice"
	authz.is_commerce_writer
}
