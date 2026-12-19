# Deploy on the PC (C:\pcagent\astra-web-api)

The ChatGPT web session only works from the network it was created on, so this runs on
Abhay's PC (the same machine/browser he signs in from), published over Tailscale Funnel.

## 1. Install (one command, PowerShell as Administrator)

```
powershell -ExecutionPolicy Bypass -File C:\pcagent\astra-web-api\deploy-pc.ps1
```

It downloads a portable Go toolchain if needed, builds `astra.exe` from aurora + `astra.patch`,
starts it on port 8091, adds the Tailscale Funnel path `/astraapi`, installs a watcher that
restarts the process, and registers a logon task `astra-web-api`.
Keys land in `C:\pcagent\astra-web-api\config.txt` (API_KEY, ADMIN_KEY).

Public base URL: `https://desktop-afoustk.taild18283.ts.net/astraapi/v1`

## 2. Sign in once, hand the token to the service

1. On the PC open https://chatgpt.com , sign in as abhaysingh1130b@gmail.com, pick workspace
   **Vaslinq's Workspace**, then close the tab (leave it closed: every page load mints a new
   token and kills the service's one).
2. Open https://chatgpt.com/api/auth/session in that browser once and copy `sessionToken`
   (also `accessToken` if present).
3. Send it to the service, which writes it and restarts itself:

```
curl -X POST http://127.0.0.1:8091/admin/session -H "X-Admin-Key: <ADMIN_KEY>" ^
     -H "Content-Type: application/json" ^
     -d "{\"session_token\":\"<sessionToken>\",\"team_id\":\"7d8fd786-0127-415a-8101-60c957e7921a\"}"
```

## 3. Test

```
curl -H "Authorization: Bearer <API_KEY>" https://desktop-afoustk.taild18283.ts.net/astraapi/v1/models
curl -X POST https://desktop-afoustk.taild18283.ts.net/astraapi/v1/chat/completions ^
  -H "Authorization: Bearer <API_KEY>" -H "Content-Type: application/json" ^
  -d "{\"model\":\"gpt-6.3-astra\",\"messages\":[{\"role\":\"user\",\"content\":\"Ek line me Hindi me batao aap kaun ho\"}]}"
```

Expected: `/v1/models` lists `gpt-6.3-astra`; the chat call returns
`choices[0].message.content` in Hindi in roughly 5-10 s.

## Notes

- Model: `gpt-6.3-astra` (alias -> workspace slug `gpt-6.3-astra-wm`).
- Token dies if the browser loads chatgpt.com after the service took it, or if it is used from
  another network. Re-run step 2 to replace it.
- Automating the ChatGPT web app is not allowed by OpenAI's terms; the account can be suspended.
