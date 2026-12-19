# astra-web-api

OpenAI-compatible API (`/v1/models`, `/v1/chat/completions`) backed by a ChatGPT
web session, built on [aurora-develop/aurora](https://github.com/aurora-develop/aurora)
with a small patch:

- `gpt-6.3-astra` (and `gpt-6.2-astra`, `gpt-6-astra`) are mapped to the
  Business-workspace slugs `*-wm` that ChatGPT exposes for team accounts.
- `POST /admin/session` with header `X-Admin-Key` replaces the stored ChatGPT
  session token and restarts the process, so the token can be rotated without
  a redeploy.

## Environment

| Variable | Meaning |
| --- | --- |
| `CHATGPT_SESSION_TOKEN` | `__Secure-next-auth.session-token` value from a signed-in ChatGPT browser session |
| `CHATGPT_TEAM_ID` | Workspace/account id for Business plans (`Chatgpt-Account-Id`) |
| `Authorization` | The API key clients must send as `Authorization: Bearer ...` |
| `ADMIN_KEY` | Key for `POST /admin/session` |

## Notes

Automating the ChatGPT web app is not permitted by OpenAI's terms of use and can
get the account suspended. Session tokens rotate/expire; refresh them through
`/admin/session`.
