package company.domains.commerce.authz

import rego.v1

is_commerce_reader if "commerce.read" in object.get(input.user, "permissions", [])

is_commerce_writer if "commerce.write" in object.get(input.user, "permissions", [])
