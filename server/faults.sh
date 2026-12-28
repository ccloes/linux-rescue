#!/usr/bin/env bash
# 🙈 SPOILERS! This file breaks the server. Reading it before you've solved the quests ruins the mystery.
#
# Runs ON the server, as root:  faults.sh <fault> [<fault> ...]
# Called by `make break-*` and `make sabotage`. setup.sh undoes everything here.
set -euo pipefail
CONF=/etc/nginx/conf.d/lantern.conf
WWW=/srv/lantern/www
DATA=/srv/lantern/data

# Make the board look 47 minutes old. Same length in, same length out, so it works on a full disk too.
age_board() {
  python3 - "$DATA/board.json" <<'PY'
import json, sys
with open(sys.argv[1], "r+") as f:
    text = f.read()
    old = str(json.loads(text)["updated"])
    f.seek(0)
    f.write(text.replace(old, str(int(old) - 47 * 60), 1))
PY
}

config() { # somebody lost a semicolon, and the web server was restarted
  sed -i 's|^\( *root .*\);|\1|' "$CONF"
  systemctl restart nginx.service >/dev/null 2>&1 || true
}

disk() { # debug logging left on; somebody deleted the log, but the program still holds it open
  systemctl stop lantern-board.service
  mkdir -p /etc/systemd/system/lantern-board.service.d
  printf '[Service]\n# temporary, for the tide bug. TODO: remove\nEnvironment=BOARD_DEBUG=1\n' \
    >/etc/systemd/system/lantern-board.service.d/debug.conf
  systemctl daemon-reload
  local free_kb
  free_kb="$(df --output=avail -k "$DATA" | tail -1)"
  fallocate -l "$((free_kb - 3000))K" "$DATA/debug.log"
  chown lantern:lantern "$DATA/debug.log"
  local start; start="$(date +%s)"
  systemctl start lantern-board.service
  for _ in $(seq 60); do
    # Really full once the board program itself can't save any more.
    [[ "$(journalctl -u lantern-board --since "@$start" -o cat)" != *"could not save the board"* ]] || break
    sleep 0.5
  done
  rm -f "$DATA/debug.log"
  age_board
}

listen() { # the site only listens to the server itself
  sed -i 's|listen 80 default_server;|listen 127.0.0.1:80 default_server;|' "$CONF"
  systemctl restart nginx.service >/dev/null 2>&1 || true
}

permissions() { # somebody "locked down" the web folder
  chown -R root:root "$WWW"
  chmod -R go-rwx "$WWW"
}

port() { # an old preview site has taken port 80, and starts at boot
  mkdir -p /opt/lantern-preview
  echo '<h1>Lantern Ferries</h1><p>New site coming soon! (preview, do not publish)</p>' >/opt/lantern-preview/index.html
  cat >/etc/systemd/system/lantern-preview.service <<'UNIT'
[Unit]
Description=Lantern Ferries preview site (old)

[Service]
ExecStart=/usr/bin/python3 -m http.server 80 --directory /opt/lantern-preview
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
  systemctl daemon-reload
  systemctl stop nginx.service
  systemctl enable -q --now lantern-preview.service
  for _ in $(seq 20); do [ -n "$(ss -Hltn 'sport = :80')" ] && break; sleep 0.25; done
  systemctl start nginx.service >/dev/null 2>&1 || true
}

owner() { # the data folder was restored from a backup as root
  chown -R root:root "$DATA"
  age_board
}

for fault in "$@"; do
  case "$fault" in
    config | disk | listen | permissions | port | owner) "$fault" ;;
    *) echo "unknown fault: $fault" >&2; exit 2 ;;
  esac
done
