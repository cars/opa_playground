.PHONY: test fmt lint tree package

test:
	opa test files/sources/... -v

fmt:
	opa fmt -w files/sources

lint:
	regal lint files/sources

tree:
	find . | sort

package:
	tar -czf opa-microservices-sample.tar.gz .
	zip -r opa-microservices-sample.zip .
