package company.services.billing.entrypoints.api

import rego.v1
import data.company.platform.authz.helpers
import data.company.services.billing.local
import data.company.org.blocklists.principals
import data.company.org.environment.prod_guardrails
import data.company.platform.ops.maintenance

default decision := helpers.deny_decision("default deny")

decision := helpers.deny_decision("blocked principal") if {
  principals.deny
}

decision := helpers.deny_decision("production guardrail") if {
  not principals.deny
  prod_guardrails.deny
}

decision := helpers.deny_decision("maintenance window") if {
  not principals.deny
  not prod_guardrails.deny
  maintenance.deny
}

decision := helpers.allow_decision("billing policy allow") if {
  not principals.deny
  not prod_guardrails.deny
  not maintenance.deny
  local.allow
}
