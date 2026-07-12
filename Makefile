SHELL := /bin/bash

.PHONY: help check test test-localstack doctor list setup grade reset localstack-up localstack-down

help:
	@printf "Available targets:\n"
	@printf "  make check                 static repository checks\n"
	@printf "  make test                  alias for the local static test suite\n"
	@printf "  make test-localstack       start/reuse LocalStack and run doctor\n"
	@printf "  make doctor                inspect the local toolchain and services\n"
	@printf "  make list                  list labs from lab.yaml metadata\n"
	@printf "  make setup LAB=<id>        create .work/<id>\n"
	@printf "  make grade LAB=<id>        grade one candidate workspace\n"
	@printf "  make reset LAB=<id>        safely reset one lab (FORCE=1 skips prompt)\n"
	@printf "  make localstack-up         reuse or start the managed LocalStack\n"
	@printf "  make localstack-down       stop only this repository's managed service\n"

check:
	@bash ./scripts/check.sh

test: check

test-localstack: localstack-up
	@bash ./scripts/lab.sh doctor

doctor:
	@bash ./scripts/lab.sh doctor

list:
	@bash ./scripts/lab.sh list

setup:
	@test -n "$(LAB)" || { printf "LAB=<lab-id> is required\n" >&2; exit 2; }
	@bash ./scripts/lab.sh setup "$(LAB)"

grade:
	@test -n "$(LAB)" || { printf "LAB=<lab-id> is required\n" >&2; exit 2; }
	@bash ./scripts/lab.sh grade "$(LAB)"

reset:
	@test -n "$(LAB)" || { printf "LAB=<lab-id> is required\n" >&2; exit 2; }
	@bash ./scripts/lab.sh reset "$(LAB)" $(if $(filter 1 true yes,$(FORCE)),--force,)

localstack-up:
	@bash ./scripts/localstack-up.sh

localstack-down:
	@bash ./scripts/localstack-down.sh
