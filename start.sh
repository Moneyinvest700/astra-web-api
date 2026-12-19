#!/bin/sh
set -e

# Prefer a plain ChatGPT access token: aurora uses it as-is, so restarts and
# redeploys do not consume it. Fall back to a session token, which aurora
# exchanges at boot (that exchange rotates the token, so it only works once).
if [ -n "$CHATGPT_ACCESS_TOKEN" ]; then
  if [ -n "$CHATGPT_TEAM_ID" ]; then
    printf '%s:%s\n' "$CHATGPT_ACCESS_TOKEN" "$CHATGPT_TEAM_ID" > /app/access_tokens.txt
  else
    printf '%s\n' "$CHATGPT_ACCESS_TOKEN" > /app/access_tokens.txt
  fi
elif [ -n "$CHATGPT_SESSION_TOKEN" ]; then
  if [ -n "$CHATGPT_TEAM_ID" ]; then
    printf '%s:%s\n' "$CHATGPT_SESSION_TOKEN" "$CHATGPT_TEAM_ID" > /app/session_tokens.txt
  else
    printf '%s\n' "$CHATGPT_SESSION_TOKEN" > /app/session_tokens.txt
  fi
else
  echo "set CHATGPT_ACCESS_TOKEN or CHATGPT_SESSION_TOKEN" >&2
  exit 1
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
