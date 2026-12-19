# astra-web-api - one-command deploy on the Windows PC (no Docker required if Go is used).
# Run in PowerShell as Administrator:  powershell -ExecutionPolicy Bypass -File C:\pcagent\astra-web-api\deploy-pc.ps1
# What it does: gets the aurora source + our patch, builds astra.exe, starts it on port 8091,
# publishes it over Tailscale Funnel at /astraapi, and installs a watcher + logon task.

param(
  [string]$Dir     = "C:\pcagent\astra-web-api",
  [int]   $Port    = 8091,
  [string]$FunnelPath = "/astraapi",
  [string]$Repo    = "https://github.com/Moneyinvest700/astra-web-api.git",
  [string]$AuroraRepo = "https://github.com/aurora-develop/aurora.git"
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $Dir | Out-Null
Set-Location $Dir

function Need($cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

# 1. Go toolchain (portable, only if not installed)
if (-not (Need go)) {
  if (-not (Test-Path "$Dir\go\bin\go.exe")) {
    Write-Host "Downloading Go 1.27 ..."
    $zip = "$Dir\go.zip"
    Invoke-WebRequest "https://go.dev/dl/go1.27.0.windows-amd64.zip" -OutFile $zip
    Expand-Archive $zip -DestinationPath $Dir -Force
    Remove-Item $zip
  }
  $env:PATH = "$Dir\go\bin;$env:PATH"
}

# 2. Source + patch
if (-not (Test-Path "$Dir\src")) { git clone --depth 1 $AuroraRepo "$Dir\src" }
if (-not (Test-Path "$Dir\astra.patch")) {
  # Download the patch directly: a git clone on Windows rewrites line endings (CRLF)
  # and the patch then fails to apply.
  Invoke-WebRequest "https://raw.githubusercontent.com/Moneyinvest700/astra-web-api/main/astra.patch" -OutFile "$Dir\astra.patch"
}
Push-Location "$Dir\src"
git config core.autocrlf false
git apply --check "$Dir\astra.patch" 2>$null
if ($LASTEXITCODE -eq 0) { git apply "$Dir\astra.patch" }
$env:GOTOOLCHAIN = "auto"
go build -o "$Dir\astra.exe" .
Pop-Location
if (-not (Test-Path "$Dir\astra.exe")) { throw "build failed" }

# 3. Config: API key (client) + admin key (/admin/session). Stored in config.txt, not in the repo.
if (-not (Test-Path "$Dir\config.txt")) {
  $apiKey   = "sk-astra-" + (-join ((48..57)+(97..122) | Get-Random -Count 32 | % {[char]$_}))
  $adminKey = "adm-"     + (-join ((48..57)+(97..122) | Get-Random -Count 32 | % {[char]$_}))
  "API_KEY=$apiKey`nADMIN_KEY=$adminKey`nPORT=$Port" | Set-Content "$Dir\config.txt"
}
Get-Content "$Dir\config.txt" | ForEach-Object {
  $k,$v = $_ -split "=",2
  if ($k -eq "API_KEY")   { $env:Authorization = $v }
  if ($k -eq "ADMIN_KEY") { $env:ADMIN_KEY     = $v }
}
$env:SERVER_PORT = "$Port"

# 4. Start (first run needs a token: see DEPLOY.md step 2)
if (-not (Test-Path "$Dir\access_tokens.txt") -and -not (Test-Path "$Dir\session_tokens.txt")) {
  "pending" | Set-Content "$Dir\session_tokens.txt"
}
$env:CHATGPT_SESSION_TOKEN = (Get-Content "$Dir\session_tokens.txt" -Raw).Split(":")[0]
$env:CHATGPT_TEAM_ID = "7d8fd786-0127-415a-8101-60c957e7921a"

# 5. Watcher: restarts astra.exe if it dies (same idea as the Venice proxy)
$watcher = @"
`$env:Authorization = '$($env:Authorization)'
`$env:ADMIN_KEY     = '$($env:ADMIN_KEY)'
`$env:SERVER_PORT   = '$Port'
while (`$true) {
  `$env:CHATGPT_SESSION_TOKEN = (Get-Content '$Dir\session_tokens.txt' -Raw).Trim().Split(':')[0]
  `$env:CHATGPT_TEAM_ID = '7d8fd786-0127-415a-8101-60c957e7921a'
  Start-Process -FilePath '$Dir\astra.exe' -WorkingDirectory '$Dir' -NoNewWindow -Wait
  Start-Sleep -Seconds 5
}
"@
$watcher | Set-Content "$Dir\watch.ps1"

# 6. Tailscale Funnel on a path, and auto-start at logon
if (Need tailscale) {
  tailscale funnel --bg --set-path $FunnelPath "http://127.0.0.1:$Port"
  $dns = (tailscale status --json | ConvertFrom-Json).Self.DNSName.TrimEnd('.')
  Write-Host "Public base URL: https://$dns$FunnelPath/v1"
} else {
  Write-Host "tailscale not found - install Tailscale and re-run, or use a cloudflared quick tunnel."
}
$action  = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Dir\watch.ps1`""
$trigger = New-ScheduledTaskTrigger -AtLogOn
Register-ScheduledTask -TaskName "astra-web-api" -Action $action -Trigger $trigger -Force | Out-Null
Start-Process powershell -ArgumentList "-WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Dir\watch.ps1`""
Write-Host "Started. Test:  curl http://127.0.0.1:$Port/ping"
