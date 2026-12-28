#!/usr/bin/env bash
# practice-server.sh up|down    A local stand-in for the EC2 server, in Docker. Linux or WSL only
# (on macOS, containers have no address you can reach directly). It runs a PRIVILEGED container.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAME="${NAME:-linux-rescue-practice}"
IMAGE="${IMAGE:-linux-rescue-practice}"
KEY="$HERE/out/$NAME.key"

case "${1:-}" in
  up)
    [ "$(uname -s)" = Linux ] || { echo "❌ This only works on Linux or WSL." >&2; exit 1; }
    docker image inspect "$IMAGE" >/dev/null 2>&1 || docker build -t "$IMAGE" "$HERE/test-server"
    mkdir -p "$HERE/out"
    [ -f "$KEY" ] || ssh-keygen -q -t ed25519 -N '' -f "$KEY"
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    docker run -d --name "$NAME" --privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run "$IMAGE" >/dev/null
    docker exec -i "$NAME" bash -c 'install -d -m 700 -o ec2-user -g ec2-user ~ec2-user/.ssh &&
      cat >~ec2-user/.ssh/authorized_keys && chown ec2-user: ~ec2-user/.ssh/authorized_keys && chmod 600 ~ec2-user/.ssh/authorized_keys' <"$KEY.pub"
    ip="$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$NAME")"
    for _ in $(seq 60); do
      ssh -i "$KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 "ec2-user@$ip" true 2>/dev/null && break
      sleep 0.5
    done
    printf 'export RESCUE_HOST=%s\nexport RESCUE_USER=ec2-user\nexport RESCUE_KEY=%s\n' "$ip" "$KEY" | tee "$HERE/out/$NAME.env"
    echo "# Put those lines in the repo's .env, then run: make server-up"
    ;;
  down)
    # Free the server's small disk first: a loop device outlives its container.
    docker exec "$NAME" bash -c 'systemctl stop lantern-board; umount /srv/lantern/data' >/dev/null 2>&1 || true
    docker rm -f "$NAME" >/dev/null && rm -f "$KEY" "$KEY.pub" "$HERE/out/$NAME.env"
    ;;
  *) echo "usage: practice-server.sh up|down" >&2; exit 2 ;;
esac
