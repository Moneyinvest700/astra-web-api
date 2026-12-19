# astra-web-api

OpenAI-compatible API (`/v1/models`, `/v1/chat/completions`) backed by a ChatGPT
web session, built on [aurora-develop/aurora](https://github.com/aurora-develop/aurora)
with a small patch:

- `gpt-6.3-astra` (and `gpt-6.2-astra`, `gpt-6-astra`) are mapped to the
  Business-workspace slugs `*-wm` that ChatGPT exposes for team accounts.
- `POST /admin/session` with header `X-Admin-Key` replaces the stored ChatGPT
  session token and restarts the process.

## Environment

| Variable | Meaning |
| --- | --- |
| `CHATGPT_ACCESS_TOKEN` | A ChatGPT `accessToken` (used as-is, no exchange). Preferred. |
| `CHATGPT_SESSION_TOKEN` | `__Secure-next-auth.session-token` from a signed-in ChatGPT browser session (aurora exchanges it at boot). |
| `CHATGPT_TEAM_ID` | Workspace/account id for Business plans (`Chatgpt-Account-Id`) |
| `Authorization` | The API key clients must send as `Authorization: Bearer ...` |
| `ADMIN_KEY` | Key for `POST /admin/session` |

## Host requirement (learned the hard way)

The ChatGPT web session is bound to the network it was created from. Tokens minted
or used from another IP (a datacenter host such as Render) are rejected with
`invalidated oauth token for user`, and the browser session itself then shows
"We couldn't load your account". Run this service on the same machine/network the
user signs in from (for example their PC behind a Tailscale Funnel), not on a
cloud host.

Only one access token is alive per session at a time: every new mint (a page load
in the signed-in browser, or an exchange) invalidates the previous one. Keep the
browser off chatgpt.com while the service runs.

## Notes

Automating the ChatGPT web app is not permitted by OpenAI's terms of use and can
get the account suspended. Session tokens rotate/expire; refresh them through
`/admin/session` (or a redeploy with a new `CHATGPT_ACCESS_TOKEN`).
