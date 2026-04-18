package company.org.environment.prod_guardrails

import rego.v1

deny if {
  input.environment == "prod"
  input.request.headers["x-break-glass"] == "true"
  not "admin" in object.get(input.user, "roles", [])
}
