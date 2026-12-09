#!/usr/bin/env bash
set -euo pipefail
zip="${1:?Missing archive}"
title="${2:?Missing title}"
temp="${RUNNER_TEMP:?Missing build workspace}"
tools="$temp/anemoia-browser-test"
npm install --prefix "$tools" --no-audit --no-fund playwright@1.56.1
"$tools/node_modules/.bin/playwright" install chromium
mkdir "$temp/anemoia-site"
unzip -q "$zip" -d "$temp/anemoia-site"
shopt -s nullglob
sites=("$temp"/anemoia-site/*/index.html)
[[ ${#sites[@]} -eq 1 ]]
site=$(basename "$(dirname "${sites[0]}")")
python3 -m http.server 8765 --bind 127.0.0.1 --directory "$temp/anemoia-site" &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
ready=0
for i in {1..15}; do
  if curl --fail --silent "http://127.0.0.1:8765/$site/" >/dev/null; then ready=1; break; fi
  sleep 1
done
[[ "$ready" -eq 1 ]]
node "$(dirname "${BASH_SOURCE[0]}")/check-web.cjs" "$tools/node_modules/playwright" "http://127.0.0.1:8765/$site/" "$title"
