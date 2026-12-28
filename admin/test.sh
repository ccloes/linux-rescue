#!/usr/bin/env bash
# Plays every quest against a local practice server: break it, see the check fail, apply the fix from
# docs/SOLUTIONS.md, see the check pass. Works on a copy of the repo, so your own .env and badges are safe.
#   test.sh          everything, three servers side by side (about a minute)
#   test.sh early    quests 1-3        test.sh late    quests 4-6        test.sh pairs    quest 7
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PART="${1:-all}"
if [ "$PART" = all ]; then
  docker image inspect linux-rescue-practice >/dev/null 2>&1 || docker build -t linux-rescue-practice "$HERE/test-server"
  logs="$(mktemp -d)"; rc=0; pids=()
  for part in early late pairs; do bash "$0" "$part" >"$logs/$part" 2>&1 & pids+=($!); done
  for pid in "${pids[@]}"; do wait "$pid" || rc=1; done
  cat "$logs"/*; rm -rf "$logs"
  if [ "$rc" = 0 ]; then echo "🎉 All good"; else echo "❌ Something failed"; fi
  exit "$rc"
fi
export NAME="linux-rescue-test-$PART"
WORK="$(mktemp -d)"
trap 'bash "$HERE/practice-server.sh" down >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT
cp -R "$HERE/.." "$WORK/repo"; cd "$WORK/repo"
rm -rf .env .state .quest .keys notes/incident.md
bash "$HERE/practice-server.sh" up >/dev/null
cp "$HERE/out/$NAME.env" .env
# shellcheck disable=SC1091
. ./.env
fails=0
on() { ssh -i "$RESCUE_KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "ec2-user@$RESCUE_HOST" "$@"; }
expect() { # pass|fail, text the output must contain, make target
  local rc=0 out; out="$(make --no-print-directory "$3" 2>&1 </dev/null)" || rc=$?
  if { [ "$1" = pass ] && [ $rc = 0 ]; } || { [ "$1" = fail ] && [ $rc != 0 ]; } && [[ "$out" == *"$2"* ]]; then
    echo "ok    $3 ($1: $2)"
  else echo "FAIL  $3: expected $1 with '$2', got exit $rc:"; echo "$out" | sed 's/^/      /'; fails=1; fi
}

expect pass "The site is healthy" server-up
if [ "$PART" = early ]; then
expect pass "The site is healthy" server-up # running it twice is safe
expect fail "isn't running" verify-site     # no badge without breaking it first

# Quest 1
word="$(on "sudo journalctl -u lantern-board | grep -o 'watchword: .*' | tail -1 | cut -d' ' -f2")"
out="$(printf 'nginx\n%s\n/srv/lantern/data\n8081\n/etc/nginx/conf.d/lantern.conf\n' "$word" | make verify-pulse 2>&1)" || fails=1
if [[ "$out" == *"BADGE UNLOCKED"* ]]; then echo "ok    verify-pulse"; else echo "FAIL  verify-pulse: $out"; fails=1; fi
expect fail "Not quite" verify-pulse

# Quest 2
expect pass "New ticket" break-site
expect fail "connection failed" verify-site
on "sudo sed -i 's|root /srv/lantern/www\$|root /srv/lantern/www;|' /etc/nginx/conf.d/lantern.conf && sudo nginx -t -q && sudo systemctl restart nginx"
expect pass "BADGE UNLOCKED" verify-site

# Quest 3
expect pass "New ticket" break-disk
sleep 11 # two more rounds of the board program: it must stay stuck
expect fail "The data disk is 100% full" verify-disk
expect fail "missing or out of date" verify-disk
[ -n "$(on "sudo lsof +L1 | grep debug.log")" ] || { echo "FAIL  lsof does not show the deleted file"; fails=1; }
on "sudo systemctl restart lantern-board"; sleep 1
expect fail "will fill up again" verify-disk # restarting alone is not a fix
on "sudo rm /etc/systemd/system/lantern-board.service.d/debug.conf && sudo systemctl daemon-reload && sudo systemctl restart lantern-board && sudo rm /srv/lantern/data/debug.log"; sleep 1
expect pass "BADGE UNLOCKED" verify-disk

fi
if [ "$PART" = late ]; then
# Quest 4 (the server half; the security group half needs AWS)
expect pass "New ticket" break-reach
[ "$(on "curl -s -o /dev/null -w '%{http_code}' http://localhost/")" = 200 ] || { echo "FAIL  site should work on the server itself"; fails=1; }
expect fail "connection failed" verify-reach
on "sudo sed -i 's|listen 127.0.0.1:80|listen 80|' /etc/nginx/conf.d/lantern.conf && sudo systemctl restart nginx"
expect pass "BADGE UNLOCKED" verify-reach

# Quest 5
expect pass "New ticket" break-forbidden
expect fail "error 403" verify-forbidden
on "sudo chmod -R 777 /srv/lantern/www"
expect fail "ANY user" verify-forbidden
on "sudo chmod 755 /srv/lantern/www && sudo chmod 644 /srv/lantern/www/index.html"
expect pass "BADGE UNLOCKED" verify-forbidden

# Quest 6
expect pass "New ticket" break-nightcall
expect fail "isn't the ferry site" verify-nightcall
expect fail "missing or out of date" verify-nightcall
on "sudo systemctl stop lantern-preview && sudo systemctl start nginx"
expect fail "again after a reboot" verify-nightcall
on "sudo systemctl disable lantern-preview 2>/dev/null; sudo chown -R lantern:lantern /srv/lantern/data"; sleep 7
expect fail "still needs" verify-nightcall
sed -i 's/^\([A-Z].*\): $/\1: something long enough/' notes/incident.md
expect pass "BADGE UNLOCKED" verify-nightcall

fi
if [ "$PART" = pairs ]; then
# Quest 7: every random pair, then reset
for pair in "config permissions" "config disk" "config owner" "listen permissions" "listen disk" "listen owner" \
  "port permissions" "port disk" "permissions disk" "permissions owner"; do
  PICK="$pair" expect pass "New ticket" sabotage
  expect fail "Not there yet" verify-sabotage
done
expect pass "The site is healthy" reset
fi

[ "$fails" = 0 ]
