# Linux Rescue: instructor console.  Run `make` in this folder.
# Student AWS keys come from the EC2 lab's admin folder (see docs/INSTRUCTOR.md).
SHELL := /bin/bash
.DEFAULT_GOAL := help
.PHONY: help test practice-server practice-server-down
help: ## Show this help
	@echo ""; echo "  🛟 Linux Rescue: instructor console"; echo ""
	@awk 'BEGIN{FS=":.*## "} /^[a-zA-Z0-9_-]+:.*## /{printf "  \033[36m%-22s\033[0m %s\n",$$1,$$2}' $(MAKEFILE_LIST); echo ""
test: ## Play every quest automatically in Docker (Linux/WSL, no AWS)
	@bash test.sh
practice-server: ## Start a local server to rehearse on without AWS (Linux/WSL + Docker)
	@bash practice-server.sh up
practice-server-down: ## Remove it
	@bash practice-server.sh down
