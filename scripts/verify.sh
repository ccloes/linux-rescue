#!/usr/bin/env bash
# verify.sh <quest>    Checks your server, then awards the badge. It only looks; it never fixes anything.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_server
quest="${1:-}"
bad=0
ok() { say "✅ $*"; }
no() { say "❌ $*"; bad=1; }

facts=""
probe() { facts="$(run_on_server probe.sh </dev/null)" || die "Can't look inside the server over SSH. Is it running? Try: make ssh"; }
fact() { sed -n "s/^$1=//p" <<<"$facts"; }

award() {
  bash "$ROOT/scripts/quest.sh" award "$1"
  if [ -n "${STARTED:-}" ]; then say "⏱️  Time to fix: $((($(date +%s) - STARTED) / 60)) min"; fi
  rm -f "$STATE/broken"
}

need_broken() { # you only earn the badge for a server that was broken first
  # shellcheck disable=SC1091
  if [ -f "$STATE/broken" ]; then . "$STATE/broken"; fi
  [ "${QUEST:-}" = "$quest" ] || die "This quest isn't running. Start it with: make $([ "$quest" = sabotage ] && echo sabotage || echo "break-$quest")"
}

check_page() { # the real home page, seen from this computer
  local page; page="$(mktemp)"
  visit / "$page"
  if [ "$HTTP" = 200 ] && grep -q 'id="board"' "$page"; then ok "The home page loads from your computer"
  elif [ "$HTTP" = 200 ]; then no "Something answers on http://$HOST, but it isn't the ferry site"
  elif [ "$HTTP" = 000 ]; then no "No answer from http://$HOST ($([ "$CURL_RC" = 28 ] && echo "timed out" || echo "connection failed"))"
  else no "http://$HOST answers with error $HTTP"; fi
  rm -f "$page"
}
check_board() {
  visit /board.json
  if [ "$HTTP" = 200 ] && [ "$(fact board_age)" -le 30 ]; then ok "The departures board is up to date"
  else no "The departures board is missing or out of date"; fi
}
check_boot() {
  if [ "$(fact nginx_enabled)" = enabled ] && [ "$(fact board_enabled)" = enabled ] && [ "$(fact stray_service)" = no ]; then
    ok "It will still work after a reboot"
  else no "It would break again after a reboot. What starts at boot that shouldn't, or doesn't and should?"; fi
}
check_not_too_open() {
  if [ "$(fact world_writable)" = no ]; then ok "Nobody got more permission than they need"
  else no "Something in the site's folders can now be changed by ANY user on the server (chmod 777?). Give back only what's needed"; fi
}
check_disk() {
  if [ "$(fact data_used)" -lt 80 ]; then ok "The data disk has room ($(fact data_used)% used)"
  else no "The data disk is $(fact data_used)% full"; fi
}
check_debug() {
  if [ "$(fact board_debug)" = off ] && [ "$(fact board_debug_config)" = off ]; then ok "Nothing is quietly filling the disk again"
  else no "The disk will fill up again: whatever was filling it is still switched on. Watch df for a minute, then find out why"; fi
}
finish() {
  [ "$bad" = 0 ] || { say ""; say "Not there yet. The ❌ line above is your next clue."; exit 1; }
  award "$quest"
}

case "$quest" in
  pulse)
    [ ! -f "$STATE/broken" ] || die "Your server is broken for another quest. Run: make reset"
    probe
    say "🩺 Five questions. Find the answers on the server (make ssh), then type them here."
    ask() { # question, right answer (a pattern), hint
      local a=""; printf '  %s ' "$1"; read -r a || true; [ -t 0 ] || echo
      a="$(tr '[:upper:]' '[:lower:]' <<<"$a" | tr -d '[:space:]')"
      if [[ "$a" =~ ^($2)$ ]]; then say "    ✅"; else say "    ❌ Not quite. Try: $3"; bad=1; fi
    }
    ask "1. Which user do nginx's worker processes run as?" "$(fact nginx_user)" "ps aux | grep nginx"
    ask "2. What is the watchword in lantern-board's log?" "$(fact watchword)" "sudo journalctl -u lantern-board | grep watchword"
    ask "3. Which folder is on its own small disk?" "/srv/lantern/data/?" "df -h"
    ask "4. Which port only answers to the server itself, for lantern-board's health check?" "(127\.0\.0\.1:)?8081" "sudo ss -ltnp"
    ask "5. Which file holds nginx's settings for this site? (full path)" "/etc/nginx/conf\.d/lantern\.conf" "ls /etc/nginx/conf.d/"
    finish
    ;;
  site)
    need_broken; probe; check_page; check_board
    if [ "$(fact nginx_config)" = ok ]; then ok "nginx's settings pass their test"; else no "nginx's settings still have a mistake (sudo nginx -t)"; fi
    check_boot; finish
    ;;
  disk)
    need_broken; probe; check_disk; check_debug; check_page; check_board; finish
    ;;
  reach)
    need_broken; probe; check_page; check_board
    if ! own_server; then
      open_to="$(command aws ec2 describe-security-groups --group-ids "$SG_ID" \
        --query 'SecurityGroups[0].IpPermissions[?FromPort!=null && FromPort<=`80` && ToPort>=`80` || IpProtocol==`-1`].[IpRanges[].CidrIp, Ipv6Ranges[].CidrIpv6][][]' --output text)" ||
        die "Could not read your security group. Run: make check"
      if [[ "$open_to" == *0.0.0.0/0* || "$open_to" == *::/0* ]]; then
        no "Port 80 is open to the whole internet. This server is only for you: remove that rule and allow just your address (/32)"
      elif [ -n "$open_to" ]; then ok "Only this address can open the site: $(tr '\n\t' '  ' <<<"$open_to")"; fi
    fi
    finish
    ;;
  forbidden)
    need_broken; probe; check_page; check_board; check_not_too_open; finish
    ;;
  nightcall | sabotage)
    need_broken; probe; check_page; check_board; check_disk; check_debug; check_not_too_open; check_boot
    if [ "$quest" = nightcall ]; then
      empty=""
      for part in "What people saw" "When" "Cause" "Fix" "Next time"; do
        text="$(sed -n "s/^$part: *//p" "$NOTE" 2>/dev/null | head -1)"
        [ "${#text}" -ge 10 ] || empty="$empty “${part}”"
      done
      if [ -z "$empty" ]; then ok "The incident note is written"; else no "notes/incident.md still needs:$empty"; fi
    fi
    finish
    ;;
  *) die "usage: verify.sh pulse|site|disk|reach|forbidden|nightcall|sabotage" ;;
esac
