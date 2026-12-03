# The index's tooling, run with a moxy built from a moxylang/moxy checkout
# beside this one (see CONTRIBUTING.md).
MOXY ?= ../moxy/build/moxy

.PHONY: check test site site-check

# every entry against the schema, offline
check:
	$(MOXY) check/validate.mxys

test:
	sh tests/run.sh $(MOXY)

# packages.moxy.codes: static files in site/dist (see site/README.md)
site:
	$(MOXY) site/build.mxys

site-check:
	$(MOXY) site/check/links.mxys
