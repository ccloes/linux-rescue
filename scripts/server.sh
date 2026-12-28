#!/usr/bin/env bash
# server.sh up|down|info|ssh|reset     Your practice server.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

wait_for_ssh() {
  local end=$((SECONDS + ${WAIT:-300}))
  until remote true 2>/dev/null; do
    [ "$SECONDS" -lt "$end" ] || die "Can't SSH to $HOST. Did your IP address change (VPN, Wi-Fi)? Run: make reset"
    say "   … waiting for SSH on $HOST"; sleep 5
  done
}

heal() {
  say "🩹 Installing the site and putting everything back to healthy"
  run_on_server setup.sh || die "Setup failed on the server. Run it again; if it still fails, make server-down and make server-up."
  rm -f "$STATE/broken"
  for _ in 1 2 3 4 5 6; do
    visit /board.json
    if [ "$HTTP" = 200 ]; then say "✅ The site is healthy: http://$HOST"; return 0; fi
    sleep 2
  done
  die "The server is set up, but http://$HOST does not answer from this computer (HTTP $HTTP, curl exit $CURL_RC)."
}

make_key() {
  local file="$ROOT/.keys/$KEY_NAME.pem"
  if aws ec2 describe-key-pairs --key-names "$KEY_NAME" >/dev/null 2>&1; then
    [ -f "$file" ] && return 0
    die "Key pair $KEY_NAME exists in AWS, but $file is missing on this computer. Run: make server-down, then make server-up"
  fi
  umask 077; mkdir -p "$ROOT/.keys"; rm -f "$file"
  aws ec2 create-key-pair --key-name "$KEY_NAME" --key-type rsa --key-format pem \
    --tag-specifications "ResourceType=key-pair,Tags=[{Key=Name,Value=$KEY_NAME},{Key=Lab,Value=ec2-lab},{Key=Student,Value=$STUDENT}]" \
    --query KeyMaterial --output text >"$file.tmp"
  mv "$file.tmp" "$file"; chmod 400 "$file"
}

output() { aws cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text; }

case "${1:-}" in
  up)
    mkdir -p "$STATE"
    if ! own_server; then
      require_student
      make_key
      status="$(command aws cloudformation describe-stacks --stack-name "$STACK" --query 'Stacks[0].StackStatus' --output text 2>/dev/null)" || status=""
      if [ "$status" = CREATE_COMPLETE ]; then
        say "ℹ️  Your server already exists, so I'll only repair it."
      else
        aws cloudformation deploy --stack-name "$STACK" --template-file "$ROOT/cloudformation/rescue-server.yaml" \
          --parameter-overrides "Student=$STUDENT" "KeyName=$KEY_NAME" "MyCidr=$(bash "$ROOT/scripts/my-ip.sh")" "InstanceType=${INSTANCE_TYPE:-t3.micro}" \
          --tags Lab=ec2-lab "Student=$STUDENT" Method=rescue
        rm -f "$ROOT/.keys/known_hosts" # a new server has a new identity
      fi
      ip="$(output PublicIp)"; sg="$(output SecurityGroupId)"
      [[ "$ip" == *.*.*.* && "$sg" == sg-* ]] || die "AWS didn't return the server's address. Run make server-up again."
      printf 'HOST=%s\nSG_ID=%s\n' "$ip" "$sg" >"$STATE/server"
    fi
    load_server
    open_firewall
    wait_for_ssh
    heal
    say "➡️  Next: quests/1-pulse.md"
    ;;
  reset)
    load_server; mkdir -p "$STATE"
    open_firewall
    wait_for_ssh
    heal
    ;;
  info)
    load_server
    # Paste-able: the quests use these names.
    say "export SERVER=$HOST"
    if [ -n "$KEY" ]; then say "export KEY=$KEY"; fi
    if [ -n "$SG_ID" ]; then say "export SG_ID=$SG_ID"; fi
    ;;
  ssh)
    load_server
    exec ssh "${SSH_OPTS[@]}" "$SSH_USER@$HOST"
    ;;
  down)
    own_server && die "This is your own server (RESCUE_HOST), so the lab won't delete it."
    require_student
    aws cloudformation delete-stack --stack-name "$STACK"
    aws cloudformation wait stack-delete-complete --stack-name "$STACK"
    aws ec2 delete-key-pair --key-name "$KEY_NAME" >/dev/null
    rm -f "$ROOT/.keys/$KEY_NAME.pem" "$ROOT/.keys/known_hosts" "$STATE/server" "$STATE/broken"
    left="$(aws ec2 describe-instances --filters "Name=tag:Student,Values=$STUDENT" "Name=tag:Method,Values=rescue" \
      "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'Reservations[].Instances[].InstanceId' --output text)"
    [ -z "$left" ] || die "Still there: $left. Run make server-down again, or tell your instructor."
    say "🧹 All clean. This lab has nothing left running in AWS."
    ;;
  *) die "usage: server.sh up|down|info|ssh|reset" ;;
esac
