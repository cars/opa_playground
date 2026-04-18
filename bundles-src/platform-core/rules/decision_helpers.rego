package company.platform.authz.helpers

import rego.v1

allow_decision(reason) := {
  "allow": true,
  "reason": reason
}

deny_decision(reason) := {
  "allow": false,
  "reason": reason
}
