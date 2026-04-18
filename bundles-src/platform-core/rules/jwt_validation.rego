package company.platform.authn.jwt

import rego.v1

valid if {
  input.token != ""
  input.user.id != ""
}
