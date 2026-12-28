#!/usr/bin/env bash
# quest.sh            show your badges
# quest.sh award NAME record a badge (called by verify.sh)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
DIR="$ROOT/.quest"
ORDER=(pulse site disk reach forbidden nightcall)
# (case statement instead of an associative array: macOS ships bash 3.2)
title() {
  case "$1" in
    pulse)     echo "🩺 Pulse Taker      — you know what healthy looks like" ;;
    site)      echo "📖 Log Reader       — brought a dead web server back" ;;
    disk)      echo "👻 Ghost Hunter     — found the file that wasn't there" ;;
    reach)     echo "🚪 Door Opener      — tested from both sides" ;;
    forbidden) echo "🔑 Key Holder       — gave back exactly enough permission" ;;
    nightcall) echo "🌙 Night Shift      — two faults, one incident note, no hints" ;;
    sabotage)  echo "😈 Saboteur's Match — fixed what a partner broke" ;;
    *) echo "$1" ;;
  esac
}
case "${1:-show}" in
  award)
    mkdir -p "$DIR"
    if [ ! -f "$DIR/$2" ]; then touch "$DIR/$2"; say ""; say "🏅 BADGE UNLOCKED: $(title "$2")"; fi
    ;;
  show)
    say "🎮 Your quest log${STUDENT:+ ($STUDENT)}"
    n=0
    for b in "${ORDER[@]}"; do
      if [ -f "$DIR/$b" ]; then say "  ✅ $(title "$b")"; n=$((n + 1)); else say "  ⬜ $(title "$b")"; fi
    done
    if [ -f "$DIR/sabotage" ]; then say "  ✅ $(title sabotage)"; fi
    say "  $n/${#ORDER[@]} badges"
    if [ "$n" = "${#ORDER[@]}" ]; then say "  👑 You're on the on-call rota. Sorry. And congratulations."; fi
    ;;
  *) die "usage: quest.sh [show|award NAME]" ;;
esac
