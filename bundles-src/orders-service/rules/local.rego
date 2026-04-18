package company.services.orders.local

import rego.v1
import data.company.platform.authn.jwt
import data.company.domains.commerce.authz

default allow := false

allow if {
  jwt.valid
  input.tenant == data.company.org.tenants.allowed[_]
  input.action == "read_order"
  authz.is_commerce_reader
}

allow if {
  jwt.valid
  input.tenant == data.company.org.tenants.allowed[_]
  input.action == "create_order"
  authz.is_commerce_writer
}
