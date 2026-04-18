package company.org.blocklists.principals

import rego.v1

blocked_users := {"suspended-user", "former-employee"}

deny if input.user.id in blocked_users
