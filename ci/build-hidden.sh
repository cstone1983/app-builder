#!/usr/bin/env bash
# Builds a private app without showing its build log: compiler messages quote source lines, and logs
# here are public. Run from the app's Gradle folder. On failure it prints only which task failed and
# how many errors there were; run the same task in the app's own repo to see them.
set -uo pipefail
task=$1
here=$(cd "$(dirname "$0")" && pwd)
log=$(mktemp)
trap 'rm -f "$log"' EXIT
chmod +x gradlew
if ./gradlew --no-daemon --no-configuration-cache --no-build-cache --no-scan --console=plain \
     --init-script "$here/unsigned.gradle" "$task" </dev/null >"$log" 2>&1; then
  echo "built $task"
else
  echo "The build failed. Its log isn't shown, because this repo is public and the app's isn't."
  grep -oE "^Execution failed for task '[A-Za-z0-9:_-]+'" "$log" | sort -u | head -5
  echo "compiler errors: $(grep -cE '^e: |: error: ' "$log")"
  exit 1
fi
