# Linux Rescue.  Run `make` to see what you can do.
# You type the real troubleshooting commands yourself (that's the point!). `make break-*` breaks your server,
# `make verify-*` checks your fix and awards the badge.
SHELL := /bin/bash
.DEFAULT_GOAL := help
PICK ?=
export TRACE INSTANCE_TYPE MY_CIDR WAIT ALLOW_ANY_IDENTITY

.PHONY: help prereqs verify-env setup check quest server-up server-down info ssh reset sabotage clean-local \
        break-site break-disk break-reach break-forbidden break-nightcall \
        verify-pulse verify-site verify-disk verify-reach verify-forbidden verify-nightcall verify-sabotage

help: ## Show this help
	@echo ""; echo "  🛟 Linux Rescue"; echo ""
	@awk 'BEGIN{FS=":.*## "} /^[a-zA-Z0-9_-]+:.*## /{printf "  \033[36m%-18s\033[0m %s\n",$$1,$$2}' $(MAKEFILE_LIST)
	@echo ""; echo "  Quests are in quests/. Start with quests/1-pulse.md"; echo ""

## ---- Setup ------------------------------------------------------------------
prereqs: ## Install the AWS CLI and friends
	@bash scripts/install-prereqs.sh
verify-env: ## Is this computer or dev container ready? (needs no AWS keys)
	@bash scripts/verify-env.sh
setup: ## Create your private .env   (FROM=<file> to use the one your instructor sent)
	@bash scripts/setup-env.sh $(if $(FROM),--from "$(FROM)") $(if $(FORCE),--force)
check: ## Check your tools and credentials
	@bash scripts/check.sh
quest: ## Show your badges
	@bash scripts/quest.sh

## ---- Your server --------------------------------------------------------------
server-up: ## Build your practice server (about 4 minutes)
	@bash scripts/check.sh && bash scripts/server.sh up
info: ## Print your server's address, key and security group (paste into your terminal)
	@bash scripts/server.sh info
ssh: ## Open a shell on your server
	@bash scripts/server.sh ssh
reset: ## 🩹 Put your server back to healthy, whatever happened to it
	@bash scripts/server.sh reset
server-down: ## 🧹 Delete the server and everything around it (do not skip!)
	@bash scripts/check.sh && bash scripts/server.sh down

## ---- Break it ------------------------------------------------------------------
break-site: ## Quest 2: the site is down
	@bash scripts/break.sh site
break-disk: ## Quest 3: no space left
	@bash scripts/break.sh disk
break-reach: ## Quest 4: works here, not there
	@bash scripts/break.sh reach
break-forbidden: ## Quest 5: forbidden
	@bash scripts/break.sh forbidden
break-nightcall: ## Quest 6: the night call
	@bash scripts/break.sh nightcall
sabotage: ## Quest 7: break a partner's server   (PICK="config owner", or random)
	@bash scripts/break.sh sabotage "$(PICK)"

## ---- Check your fix (each one awards a badge) ------------------------------------
verify-pulse: ## Quest 1: five questions about a healthy server
	@bash scripts/verify.sh pulse
verify-site: ## Quest 2
	@bash scripts/verify.sh site
verify-disk: ## Quest 3
	@bash scripts/verify.sh disk
verify-reach: ## Quest 4
	@bash scripts/verify.sh reach
verify-forbidden: ## Quest 5
	@bash scripts/verify.sh forbidden
verify-nightcall: ## Quest 6: also checks notes/incident.md
	@bash scripts/verify.sh nightcall
verify-sabotage: ## Quest 7
	@bash scripts/verify.sh sabotage

clean-local: ## Forget your badges and incident note (does NOT touch your server)
	@rm -rf .quest notes/incident.md && echo "🧽 Badges and incident note cleared. Your server is untouched."
