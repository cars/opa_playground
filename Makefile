.PHONY: test fmt lint tree build-local clean bundles validate plan apply opactl-check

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

# --- OCP workflow (requires opactl) -----------------------------------------
# These targets invoke the OPA Control Plane CLI to build / validate / push
# the CRs under config.d/. opactl owns the actual bundle composition; the
# local `build-local` target above only compiles Rego for sanity-checking.
#
# Command names and flags below are the commonly-used ones — verify with
# `opactl <cmd> --help` against your installed version, since the CLI surface
# has evolved across OCP releases.

OPACTL     ?= opactl
OCP_SERVER ?= http://localhost:8282
OCP_CONFIG ?= config.d

opactl-check:
	@command -v $(OPACTL) >/dev/null 2>&1 || { \
	  echo "opactl not installed."; \
	  echo "See https://github.com/StyraInc/opa-control-plane for install instructions."; \
	  exit 1; \
	}

# Build every Bundle declared in config.d/bundles/, producing one tarball per
# Bundle under dist/bundles/. Use this in CI to fail fast if the CR graph
# fails to compose (missing Source, conflicting roots, etc.).
bundles: opactl-check | dist
	$(OPACTL) build --config $(OCP_CONFIG) --output dist/bundles

# Validate the CR YAML against OCP's schema without building or contacting
# a server. Good pre-commit gate.
validate: opactl-check
	$(OPACTL) validate $(OCP_CONFIG)

# Dry-run against a remote OCP server: show what `apply` would change.
plan: opactl-check
	$(OPACTL) plan --server $(OCP_SERVER) --config $(OCP_CONFIG)

# Push the CRs to a remote OCP server. OCP then composes bundles and
# distributes them to the target declared on each Bundle. Override the
# target:
#   make apply OCP_SERVER=https://ocp.prod.example.com
apply: opactl-check
	$(OPACTL) apply --server $(OCP_SERVER) --config $(OCP_CONFIG)
