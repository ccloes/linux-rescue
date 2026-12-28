#!/usr/bin/env bash
# Runs ON the server, as root. Installs the Lantern Ferries site, and puts everything back to healthy.
# Safe to run again at any time: `make server-up` and `make reset` both use it.
set -euo pipefail
FILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/files"
DATA=/srv/lantern/data
IMG=/var/lib/lantern-data.img

grep -q '^ID="amzn"' /etc/os-release || { echo "❌ This lab expects Amazon Linux 2023." >&2; exit 1; }
rpm -q nginx python3 lsof e2fsprogs findutils >/dev/null 2>&1 || dnf install -y -q nginx python3 lsof e2fsprogs findutils >/dev/null

# --- Undo anything a quest (or a partner) left behind
systemctl disable --now lantern-preview.service >/dev/null 2>&1 || true
rm -rf /etc/systemd/system/lantern-preview.service /opt/lantern-preview /etc/systemd/system/lantern-board.service.d
systemctl stop lantern-board.service 2>/dev/null || true

# --- User and folders
id lantern >/dev/null 2>&1 || useradd --system --home-dir /srv/lantern --shell /sbin/nologin lantern
mkdir -p "$DATA" /srv/lantern/www /opt/lantern /etc/lantern

# --- The data folder is its own small (100 MB) disk, so filling it can't hurt the rest of the server
if [ ! -f "$IMG" ]; then
  truncate -s 100M "$IMG"
  mkfs.ext4 -q -m 0 "$IMG"
fi
grep -q " $DATA " /etc/fstab || echo "$IMG $DATA ext4 loop,nofail 0 0" >>/etc/fstab
systemctl daemon-reload
mountpoint -q "$DATA" || mount "$DATA"
rm -f "$DATA/debug.log" "$DATA/board.json.tmp"

# --- The site
install -m 755 "$FILES/board.py" /opt/lantern/board.py
rm -f /srv/lantern/www/index.html
install -m 644 "$FILES/index.html" /srv/lantern/www/index.html
chown -R lantern:lantern /srv/lantern
chmod 755 /srv/lantern /srv/lantern/www "$DATA"

if [ ! -f /etc/lantern/board.env ]; then
  words=(anchor barnacle compass dinghy estuary foghorn galley halyard keel lighthouse mooring rudder)
  echo "WATCHWORD=${words[RANDOM % ${#words[@]}]}-$((RANDOM % 90 + 10))" >/etc/lantern/board.env
fi

# --- Services
install -m 644 "$FILES/nginx.conf" /etc/nginx/nginx.conf
install -m 644 "$FILES/lantern.conf" /etc/nginx/conf.d/lantern.conf
install -m 644 "$FILES/lantern-board.service" /etc/systemd/system/lantern-board.service
systemctl daemon-reload
systemctl reset-failed nginx.service lantern-board.service 2>/dev/null || true
systemctl enable -q nginx.service lantern-board.service
systemctl restart lantern-board.service nginx.service
