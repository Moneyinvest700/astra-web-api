#!/bin/sh
set -e

if [ -z "$CHATGPT_SESSION_TOKEN" ]; then
  echo "CHATGPT_SESSION_TOKEN is not set" >&2
  exit 1
fi

# aurora reads its account pool from session_tokens.txt in the working directory.
if [ -n "$CHATGPT_TEAM_ID" ]; then
  printf '%s:%s\n' "$CHATGPT_SESSION_TOKEN" "$CHATGPT_TEAM_ID" > /app/session_tokens.txt
else
  printf '%s\n' "$CHATGPT_SESSION_TOKEN" > /app/session_tokens.txt
fi

cat > /app/.env <<ENVEOF
SERVER_HOST=0.0.0.0
SERVER_PORT=${PORT:-8080}
FREE_ACCOUNTS=false
ENABLE_EXTERNAL_TOKEN=false
ENABLE_HISTORY=false
STREAM_MODE=true
ENVEOF

exec /app/aurora
