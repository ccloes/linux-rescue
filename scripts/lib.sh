#!/usr/bin/env bash
# Shared helpers. Sourced by the other scripts.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE="$ROOT/.state"
NOTE="$ROOT/notes/incident.md"

# Teaching aid: print aws commands right before they run. Silence with: make TRACE=0 <target>
exec 3>&2
aws() {
  if [ "${TRACE:-1}" = 1 ]; then { printf '  $ aws'; printf ' %q' "$@"; printf '\n'; } >&3; fi
  command aws "$@"
}

say() { printf '%s\n' "$*"; }
die() { printf '❌ %s\n' "$*" >&2; exit 1; }

# Your private settings. Clear any other AWS login first, so the lab's keys are never mixed with it.
if [ -f "$ROOT/.env" ]; then
  unset AWS_PROFILE AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
  # shellcheck disable=SC1091
  set -a; . "$ROOT/.env"; set +a
fi

own_server() { [ -n "${RESCUE_HOST:-}" ]; } # true when you brought your own server instead of using AWS

require_student() {
  [[ "${STUDENT:-}" =~ ^[a-z][a-z0-9]{1,15}$ ]] && [ "$STUDENT" != yourname ] ||
    die "STUDENT is not set (2-16 lowercase letters/digits, starting with a letter). Run: make setup"
  STACK="ec2lab-$STUDENT-rescue"
  KEY_NAME="ec2lab-$STUDENT-rescue-key"
}

# Sets HOST, SSH_USER, KEY, SG_ID and the ssh options for your server.
load_server() {
  if own_server; then
    HOST="$RESCUE_HOST"; SSH_USER="${RESCUE_USER:-ec2-user}"; SG_ID=""
    KEY="${RESCUE_KEY:-}"; KEY="${KEY/#\~/$HOME}"
  else
    require_student
    [ -f "$STATE/server" ] || die "You don't have a server yet. Run: make server-up"
    # shellcheck disable=SC1091
    . "$STATE/server"
    SSH_USER=ec2-user; KEY="$ROOT/.keys/$KEY_NAME.pem"
  fi
  mkdir -p "$ROOT/.keys"
  SSH_OPTS=(-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$ROOT/.keys/known_hosts" -o ConnectTimeout=8 -o LogLevel=ERROR)
  if [ -n "$KEY" ]; then SSH_OPTS+=(-i "$KEY" -o IdentitiesOnly=yes); fi
}

remote() { ssh "${SSH_OPTS[@]}" -o BatchMode=yes "$SSH_USER@$HOST" "$@"; }

# Copy server/ over, run one of its scripts as root, then remove it so no spoilers are left behind.
run_on_server() { # script [args...]
  COPYFILE_DISABLE=1 tar -C "$ROOT" -cf - server |
    remote "d=\$(mktemp -d) && tar -C \$d -xf - && sudo bash \$d/server/$*; rc=\$?; rm -rf \$d; exit \$rc"
}

# What a visitor sees from THIS computer. Sets HTTP (status code, 000 = no answer) and CURL_RC.
visit() { # path [output file]
  CURL_RC=0
  HTTP="$(curl -s --noproxy '*' --max-time 8 -o "${2:-/dev/null}" -w '%{http_code}' "http://$HOST$1")" || CURL_RC=$?
}

# Make sure this computer's address may use SSH and HTTP. Opens nothing to anyone else.
open_firewall() {
  own_server && return 0
  local cidr port out
  cidr="$(bash "$ROOT/scripts/my-ip.sh")"
  for port in 22 80; do
    out="$(aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port "$port" --cidr "$cidr" 2>&1 >/dev/null)" ||
      [[ "$out" == *InvalidPermission.Duplicate* ]] || die "Could not open port $port: $out"
  done
}
