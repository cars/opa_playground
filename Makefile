.PHONY: test fmt lint tree build-local clean

# In OCP, bundles are built server-side from Source CRs in config.d/sources/.
# Locally we treat each Source dir as a separate positional arg to opa test
# so its data.json loads at the bundle data root (matching what OCP produces).
SOURCES := \
  policies/services/orders \
  policies/services/billing \
  policies/platform/authn \
  policies/platform/authz \
  policies/platform/ops \
  policies/domains/commerce \
  policies/org/blocklists \
  policies/org/environment \
  data/tenants \
  data/blocklists \
  data/break-glass

test:
	opa test $(SOURCES) -v

fmt:
	opa fmt -w policies

lint:
	regal lint policies

# Local smoke build — produces one monolithic tarball for quick `opa eval`
# or `opa run -s` experimentation. Production bundles are built by OCP
# from the Bundle/Stack CRs in config.d/.
build-local: dist
	opa build --ignore='*_test.rego' $(SOURCES) -o dist/local-smoke.tar.gz

dist:
	mkdir -p dist

clean:
	rm -rf dist

tree:
	find . -not -path './.git*' -not -path './dist*' | sort
