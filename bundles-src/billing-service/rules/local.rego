package company.services.billing.local

import rego.v1
import data.company.platform.authn.jwt
import data.company.domains.commerce.authz

default allow := false

allow if {
  jwt.valid
  input.tenant == data.company.org.tenants.allowed[_]
  input.action == "read_invoice"
  authz.is_commerce_reader
}

allow if {
  jwt.valid
  input.tenant == data.company.org.tenants.allowed[_]
  input.action == "pay_invoice"
  authz.is_commerce_writer
}
