#!/usr/bin/env bash
# Checks your tools, and that your credentials are the lab ones.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
missing=()
tools=(ssh curl tar); own_server || tools+=(aws)
for t in "${tools[@]}"; do command -v "$t" >/dev/null 2>&1 || missing+=("$t"); done
[ "${#missing[@]}" = 0 ] || die "Missing tools: ${missing[*]}. Run: make prereqs"

if own_server; then
  load_server
  remote "sudo -n true" || die "Can't SSH to $SSH_USER@$HOST with passwordless sudo. Check the RESCUE_ settings in .env"
  say "✅ Tools OK, using your own server $SSH_USER@$HOST"
  exit 0
fi

aws() { command aws "$@"; } # no need to show these
[[ "$(aws --version 2>&1)" == aws-cli/2* ]] || die "AWS CLI v2 is required. Run: make prereqs"
require_student
arn="$(aws sts get-caller-identity --query Arn --output text 2>&1)" || die "AWS credentials are not working:
   $arn
   No .env yet? Run: make setup   (or: make setup FROM=<file your instructor sent>)"
if [ "${ALLOW_ANY_IDENTITY:-0}" != 1 ] && [[ "$arn" != *"user/ec2lab/ec2lab-student-$STUDENT" ]]; then
  die "You are signed in as $arn
   but this lab expects ...user/ec2lab/ec2lab-student-$STUDENT. Stopping, so we never touch the wrong account. Check .env"
fi
say "✅ Tools OK, credentials OK ($arn), region ${AWS_DEFAULT_REGION:-?}"
