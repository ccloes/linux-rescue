#!/usr/bin/env bash
# break.sh <quest>              put the server back to healthy, then break it for that quest
# break.sh sabotage ["a b"]     two faults, for the partner swap (random when you don't pick)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_server
quest="${1:-}"

# Remove every rule that opens port 80, whatever address it is for.
close_web() {
  own_server && return 0
  local cidr
  for cidr in $(command aws ec2 describe-security-groups --group-ids "$SG_ID" \
    --query 'SecurityGroups[0].IpPermissions[?FromPort==`80`].IpRanges[].CidrIp' --output text); do
    command aws ec2 revoke-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 80 --cidr "$cidr" >/dev/null
  done
}

case "$quest" in
  site)      faults="config";      symptom="“The website is down. My browser says it can't connect.”" ;;
  disk)      faults="disk";        symptom="“The page opens, but the ferry times have been stuck for ages.”" ;;
  reach)     faults="listen";      symptom="“I'm logged in to the server and the site works there. From my laptop, nothing.”" ;;
  forbidden) faults="permissions"; symptom="“The site just says 403 Forbidden. It worked before somebody tidied up.”" ;;
  nightcall) faults="port owner";  symptom="“Customers say the website is wrong. Please fix it.” That's the whole message." ;;
  sabotage)
    symptom="“Something is wrong with the site.”"
    if [ -n "${2:-}" ]; then
      faults="$2"
      for f in $faults; do
        case "$f" in config | disk | listen | permissions | port | owner) ;; *) die "Unknown fault '$f'. Pick from: config disk listen permissions port owner" ;; esac
      done
      case " $faults " in *" disk "*" owner "* | *" owner "*" disk "*) die "disk and owner can't be combined. Pick another pair." ;; esac
    else
      pairs=("config permissions" "config disk" "config owner" "listen permissions" "listen disk" "listen owner"
        "port permissions" "port disk" "permissions disk" "permissions owner")
      faults="${pairs[RANDOM % ${#pairs[@]}]}"
    fi ;;
  *) die "usage: break.sh site|disk|reach|forbidden|nightcall|sabotage" ;;
esac

mkdir -p "$STATE"
say "🔧 Getting the server ready…"
TRACE=0 open_firewall
run_on_server setup.sh || die "Could not prepare the server. Try: make reset"
sleep 1 # let the board write its first update
# shellcheck disable=SC2086
run_on_server faults.sh $faults || die "Could not set up the quest. Try: make reset"
if [ "$quest" = reach ]; then close_web; fi
if [ "$quest" = nightcall ]; then rm -f "$NOTE"; cp "$ROOT/notes/incident-template.md" "$NOTE"; fi
printf 'QUEST=%s\nSTARTED=%s\n' "$quest" "$(date +%s)" >"$STATE/broken"

say ""
say "📟 New ticket:"
say "   $symptom"
say ""
say "   Look first, from here:   http://$HOST"
say "   Then get in:             make ssh"
say "   When you think it's fixed: make verify-$quest"
