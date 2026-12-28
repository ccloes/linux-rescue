#!/usr/bin/env bash
# Runs ON the server, as root. Only looks, never changes anything. Prints name=value lines for scripts/verify.sh.
DATA=/srv/lantern/data
p() { printf '%s=%s\n' "$1" "$2"; }

p nginx_active "$(systemctl is-active nginx)"
p nginx_enabled "$(systemctl is-enabled nginx 2>/dev/null)"
if nginx -t >/dev/null 2>&1; then p nginx_config ok; else p nginx_config bad; fi
p nginx_user "$(ps -o user= -C nginx | grep -v '^root' | sort -u | head -1)"
p board_active "$(systemctl is-active lantern-board)"
p board_enabled "$(systemctl is-enabled lantern-board 2>/dev/null)"
updated="$(sed -n 's/.*"updated": \([0-9]*\).*/\1/p' "$DATA/board.json" 2>/dev/null)"
p board_age "$(($(date +%s) - ${updated:-0}))"
p data_used "$(df --output=pcent "$DATA" | tail -1 | tr -dc 0-9)"
pid="$(systemctl show -p MainPID --value lantern-board)"
if [ "${pid:-0}" != 0 ] && tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null | grep -q '^BOARD_DEBUG=1'; then p board_debug on; else p board_debug off; fi
if systemctl cat lantern-board 2>/dev/null | grep -q '^Environment=.*BOARD_DEBUG=1'; then p board_debug_config on; else p board_debug_config off; fi
if ss -Hltn 'sport = :80' | awk '{print $4}' | grep -qvE '^(127\.|\[::1\])'; then p port80 public; else p port80 private; fi
if [ -n "$(find /srv/lantern/www "$DATA" -perm -o+w ! -type l 2>/dev/null | head -1)" ]; then p world_writable yes; else p world_writable no; fi
if systemctl is-enabled lantern-preview >/dev/null 2>&1; then p stray_service yes; else p stray_service no; fi
p watchword "$(sed -n 's/^WATCHWORD=//p' /etc/lantern/board.env)"
