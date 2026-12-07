#!/bin/zsh
# Build with ./build.sh first (test tools required). Uses only a fresh /tmp store.
# Optional argument: a separate release .app, for before/after comparisons.
set -euo pipefail
app=${1:-"$HOME/Applications/OpenBoard.app"}
output=$(mktemp -d /tmp/OpenBoard-profile.XXXXXX)
print "Drag profile: $output"
APP_STORE="$output/store.sqlite" APP_SEED=1 APP_DRAG_PROFILE="$output/report.json" \
  caffeinate -d -u "$app/Contents/MacOS/OpenBoard" > "$output/run.log" 2>&1
cat "$output/run.log"
if grep -Eq '"callbacks"[[:space:]]*:[[:space:]]*0([,[:space:]]|$)' "$output/report.json"; then
  print -u2 "Invalid profile: a phase received no display callbacks. Check the display session and retry."
  exit 1
fi
print "Main-run-loop callback intervals and rendering counters: $output/report.json"
print "These intervals are not GPU presentation times. Compare identical release builds and workloads."
