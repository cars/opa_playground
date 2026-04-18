package company.platform.authn.jwt.tests

import rego.v1

# Existing `valid` behavior preserved — token + user.id present → valid.
test_valid_token_and_user if {
	data.company.platform.authn.jwt.valid with input as {"token": "abc", "user": {"id": "alice"}}
}

test_empty_token_invalid if {
	not data.company.platform.authn.jwt.valid with input as {"token": "", "user": {"id": "alice"}}
}

# New `trusted_issuer` predicate checks input.claims.iss against data allowlist.
test_trusted_issuer_known if {
	data.company.platform.authn.jwt.trusted_issuer with input as {"claims": {"iss": "https://auth.example.com/"}}
}

test_trusted_issuer_unknown if {
	not data.company.platform.authn.jwt.trusted_issuer with input as {"claims": {"iss": "https://evil.example.com/"}}
}

test_trusted_issuer_missing_claims if {
	not data.company.platform.authn.jwt.trusted_issuer with input as {}
}
