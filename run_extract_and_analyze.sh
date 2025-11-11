#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   run_extract_and_analyze.sh [X_URL] [MIN_COUNT] [MAX_ITER]
# Env:
#   LAUNCH_CHROME=1  # auto-launch Chrome with dedicated profile if CDP not reachable

BASE_DIR="$HOME/DE2025"
VENV="$BASE_DIR/.venv"
LIST_URL="${1:-https://x.com/i/lists/1248688231681372160}"
MIN_COUNT="${2:-120}"
MAX_ITER="${3:-260}"
CDP_HTTP="http://localhost:9222"
CDP_ENDPOINT="$CDP_HTTP"

mkdir -p "$BASE_DIR/data"

# If requested or CDP not up, launch Chrome with dedicated user-data-dir and List URL
if ! curl -fsS "$CDP_HTTP/json/version" >/dev/null 2>&1; then
  if [[ "${LAUNCH_CHROME:-0}" == "1" ]]; then
    echo "[info] CDP not up; launching managed Chrome..."
    bash "$BASE_DIR/scripts/launch_chrome_with_cdp.sh" "$LIST_URL"
  else
    echo "[error] Chrome DevTools is not reachable at $CDP_ENDPOINT"
    echo "[hint] Either re-run with LAUNCH_CHROME=1 or relaunch Chrome manually:"
    echo "       /Applications/Google\\ Chrome.app/Contents/MacOS/Google\\ Chrome --user-data-dir=\"$HOME/DE2025/chrome-profile\" --remote-debugging-port=9222 --profile-directory=\"Default\" \"$LIST_URL\""
    exit 1
  fi
fi

# Discover WS endpoint (no python dependency)
WS_URL=$(curl -fsS "$CDP_HTTP/json/version" | sed -n 's/.*"webSocketDebuggerUrl":"\([^"]*\)".*/\1/p' || true)
if [ -n "$WS_URL" ]; then
  CDP_ENDPOINT="$WS_URL"
fi

# Derive a slug from the URL (prefer list ID, else sanitize)
LIST_ID=$(echo "$LIST_URL" | sed -E 's#.*/i/lists/([0-9]+).*#\1#' || true)
if [[ -n "$LIST_ID" && "$LIST_ID" != "$LIST_URL" ]]; then
  SLUG="list-$LIST_ID"
else
  SLUG="timeline-$(echo "$LIST_URL" | tr '/:?=&' '_' | sed -E 's/[^A-Za-z0-9_]+/_/g')"
fi
OUT_BASE="$BASE_DIR/data/$SLUG"
mkdir -p "$OUT_BASE"

source "$VENV/bin/activate"

echo "[info] Extracting tweets for $LIST_URL ..."
python "$BASE_DIR/scripts/attach_extract_x_list.py" \
  --cdp "$CDP_ENDPOINT" \
  --target-url "$LIST_URL" \
  --min-count "$MIN_COUNT" \
  --max-iter "$MAX_ITER" \
  --out-prefix "$OUT_BASE/tweets" || {
    echo "[error] Extraction failed"; exit 2; }

LATEST_JSONL=$(ls -t "$OUT_BASE"/tweets-*.jsonl 2>/dev/null | head -n1 || true)
LATEST_JSON=$(ls -t "$OUT_BASE"/tweets-*.json 2>/dev/null | head -n1 || true)
INPUT="${LATEST_JSONL:-$LATEST_JSON}"
if [[ -z "$INPUT" ]]; then
  echo "[error] No tweets file found in $OUT_BASE"
  exit 3
fi

echo "[info] Analyzing $INPUT ..."
python "$BASE_DIR/scripts/analyze_tweets.py" "$INPUT" --out-dir "$OUT_BASE"

echo "[done] See $OUT_BASE/news_update.md"
