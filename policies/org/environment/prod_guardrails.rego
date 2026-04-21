package company.org.environment.prod_guardrails

import rego.v1
#import data.company.org.break_glass


authorized_for_break_glass if {
	some role in object.get(input.user, "roles", [])
	role in data.company.org.break_glass.allowed_roles
	#role in break_glass.allowed_roles
}


deny if {
	input.environment == "prod"
	input.request.headers["x-break-glass"] == "true"
	not authorized_for_break_glass
}
