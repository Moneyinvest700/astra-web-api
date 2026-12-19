# Hands the ChatGPT session token to the running service.
# 1) In the PC browser: open https://chatgpt.com , log in, close the tab.
# 2) Open https://chatgpt.com/api/auth/session once, select the whole page (Ctrl+A, Ctrl+C).
# 3) Run:  powershell -ExecutionPolicy Bypass -File C:\pcagent\astra-web-api\set-token.ps1
# It reads the token from the clipboard, posts it to the local service and prints the answer.

param([string]$Dir = "C:\pcagent\astra-web-api", [int]$Port = 8091)

$ErrorActionPreference = "Stop"
$cfg = @{}
Get-Content "$Dir\config.txt" | ForEach-Object { $k,$v = $_ -split "=",2; $cfg[$k] = $v }

$raw = Get-Clipboard -Raw
$token = $null
try {
  $j = $raw | ConvertFrom-Json
  if ($j.sessionToken) { $token = $j.sessionToken }
  elseif ($j.accessToken) { $token = $j.accessToken }
} catch { }
if (-not $token -and $raw -match 'eyJ[A-Za-z0-9._-]{100,}') { $token = $matches[0] }
if (-not $token) { throw "Clipboard me session token nahi mila. chatgpt.com/api/auth/session page Ctrl+A, Ctrl+C karke dobara chalao." }

$body = @{ session_token = $token; team_id = "7d8fd786-0127-415a-8101-60c957e7921a" } | ConvertTo-Json
$resp = Invoke-RestMethod -Method Post -Uri "http://127.0.0.1:$Port/admin/session" `
        -Headers @{ "X-Admin-Key" = $cfg["ADMIN_KEY"] } -ContentType "application/json" -Body $body
$resp | ConvertTo-Json -Compress
Write-Host "Token set. Service restart ho rahi hai (~10s)."
Start-Sleep -Seconds 12
$models = Invoke-RestMethod -Uri "http://127.0.0.1:$Port/v1/models" -Headers @{ "Authorization" = "Bearer " + $cfg["API_KEY"] }
($models.data | Where-Object { $_.id -like "*astra*" } | ForEach-Object { $_.id }) -join ", "
