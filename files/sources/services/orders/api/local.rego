package company.services.orders.local

import data.company.domains.commerce.authz
import data.company.platform.authn.jwt
import rego.v1

default allow := false

allow if {
	jwt.valid
	input.action == "read_order"
	authz.is_commerce_reader
}

allow if {
	jwt.valid
	input.action == "create_order"
	authz.is_commerce_writer
}
