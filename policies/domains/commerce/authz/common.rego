package company.domains.commerce.authz

import rego.v1

is_commerce_reader if "commerce.read" in object.get(input.user, "permissions", [])
is_commerce_writer if "commerce.write" in object.get(input.user, "permissions", [])

is_high_severity(action) if action in data.company.domains.commerce.high_severity_actions

requires_mfa(action) if data.company.domains.commerce.actions[action].requires_mfa
