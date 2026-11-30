#!/usr/bin/env bash
# Usage: check-figures.sh report.html [out_dir]
#
# Opens the report in headless Chromium, stops every animated figure at each
# frame and screenshots it at 400px and 1280px, then checks reduced-motion and
# no-JS views and writes a contact sheet. Prints JSON like `kb.py htmlcheck`.
# Exit 0 pass, 1 problems found, 2 could not run (no node, no browser).
set -euo pipefail
PW_VER=1.65.1
here=$(cd "$(dirname "$0")" && pwd)
cache=${XDG_CACHE_HOME:-$HOME/.cache}/vh1981/playwright

[ $# -ge 1 ] || { sed -n 2,7p "$0" | sed 's/^# \{0,1\}//'; exit 2; }
# cron 의 PATH 에는 nvm 의 node 가 없다. 가장 새 버전을 찾아 앞에 붙인다
if ! command -v node >/dev/null; then
  nb=$(ls -d "$HOME"/.nvm/versions/node/*/bin 2>/dev/null | sort -V | tail -1)
  [ -n "$nb" ] && PATH="$nb:$PATH"
fi
command -v node >/dev/null || { echo '{"ok": null, "skipped": "node 가 없다"}'; exit 2; }
if ! NODE_PATH="$cache/node_modules" node -e "require('playwright-core')" 2>/dev/null; then
  echo "playwright-core@$PW_VER 를 $cache 에 설치한다" >&2
  npm install --prefix "$cache" --no-audit --no-fund --silent "playwright-core@$PW_VER" >&2 \
    || { echo '{"ok": null, "skipped": "playwright-core 설치 실패"}'; exit 2; }
fi
NODE_PATH="$cache/node_modules" exec node "$here/check-figures.cjs" "$@"
