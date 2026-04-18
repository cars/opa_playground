package company.platform.ops.maintenance

import rego.v1

deny if {
  input.environment == "prod"
  input.operation == "write"
  object.get(input, "maintenance_mode", false)
}
