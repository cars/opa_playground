package company.platform.authn.jwt

import rego.v1

valid if {
	input.token != ""
	input.user.id != ""
}

# Predicate for services that want to enforce issuer allowlisting.
# Not composed into `valid` so existing callers keep their current behavior.
trusted_issuer if {
	object.get(input, "claims", {}).iss in data.company.platform.authn.trusted_issuers
}
