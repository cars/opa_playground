.PHONY: test fmt lint tree build build-services clean package

BUNDLE_DIRS := bundles/platform-core bundles/domain-commerce bundles/org-guardrails bundles/orders-service bundles/billing-service
SERVICES    := orders billing
DIST        := dist

test:
	opa test policies $(BUNDLE_DIRS) -v

fmt:
	opa fmt -w policies

lint:
	regal lint policies

# Monolithic build: one bundle containing all policies + merged data.
# Suitable for the centralized OPA deployment pattern.
build: $(DIST)
	opa build --ignore='*_test.rego' policies $(BUNDLE_DIRS) -o $(DIST)/all-policies.tar.gz

# Per-service builds via partial evaluation: each bundle inlines only the
# policies reachable from its entrypoint. Suitable for the sidecar pattern.
build-services: $(DIST)
	@for svc in $(SERVICES); do \
		echo "building $$svc-service..."; \
		opa build --ignore='*_test.rego' -O 1 \
			-e company/services/$$svc/entrypoints/api/decision \
			policies $(BUNDLE_DIRS) \
			-o $(DIST)/$$svc-service.tar.gz; \
	done

$(DIST):
	mkdir -p $(DIST)

clean:
	rm -rf $(DIST)

tree:
	find . -not -path './.git*' -not -path './dist*' | sort

package:
	tar -czf opa-microservices-sample.tar.gz --exclude='./.git' --exclude='./dist' .
