package company.platform.authn.principal

import rego.v1

principal := {
  "id": input.user.id,
  "roles": object.get(input.user, "roles", []),
  "tenant": object.get(input.user, "tenant", "")
}
