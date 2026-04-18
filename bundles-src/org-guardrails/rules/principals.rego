package company.org.blocklists.principals

import rego.v1

blocked_users := {u | u := data.company.org.blocklists.users[_]}

deny if input.user.id in blocked_users
