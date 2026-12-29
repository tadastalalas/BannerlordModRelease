# Saves the Nexus API key as the secret NEXUSMODS_API_KEY in the GitHub repositories of all mods. Run it yourself, once:
#   powershell -ExecutionPolicy Bypass -File D:\Modding\Bannerlord\ModRelease\Set-NexusKey.ps1
# It asks for the key and shows only dots. The key goes to Nexus (one test call) and to GitHub, never to the screen or a file.
#   (nothing)  only repositories that do not have it yet
#   -Replace   all of them, after a new key was made on Nexus
#   -List      only shows who has it, asks for nothing
param([switch]$Replace, [switch]$List)

$ErrorActionPreference = 'Stop'
$OutputEncoding = [Text.Encoding]::ASCII
$gh = "$env:ProgramFiles\GitHub CLI\gh.exe"
$name = 'NEXUSMODS_API_KEY'
$notMods = 'BannerlordModRelease', 'BannerlordMilitaryAIOverhaul-Community'

$owner = & $gh api user --jq .login
if ($LASTEXITCODE) { throw 'Not logged in to GitHub: run "gh auth login" first.' }
$repos = & $gh repo list $owner --limit 200 --no-archived --json name --jq '.[].name' | Where-Object { $notMods -notcontains $_ } | Sort-Object

$todo = foreach ($repo in $repos) {
    $has = (& $gh secret list --repo "$owner/$repo" --json name --jq '.[].name') -contains $name
    if ($LASTEXITCODE) { throw "Cannot read the secrets of $repo" }
    if ($List) { Write-Host ("{0,-4} {1}" -f $(if ($has) { 'yes' } else { 'no' }), $repo) }
    elseif ($Replace -or -not $has) { $repo }
}
if ($List) { return }
if (-not $todo) { Write-Host 'Every repository has the key already.'; return }

Write-Host "The key goes to $(@($todo).Count) repositories:`n  $($todo -join "`n  ")"
$secure = Read-Host 'Nexus API key (Enter alone = cancel)' -AsSecureString
$key = (New-Object Net.NetworkCredential '', $secure).Password.Trim()
if (-not $key) { Write-Host 'Cancelled.'; return }

# Asks Nexus for the files of one mod: works only with a key.
try { $null = Invoke-RestMethod 'https://api.nexusmods.com/v3/mods/13632226213434/files' -Headers @{ apikey = $key } -UseBasicParsing }
catch { throw "Nexus does not accept this key, nothing was saved. ($($_.Exception.Message))" }

foreach ($repo in $todo) {
    $key | & $gh secret set $name --repo "$owner/$repo"
    if ($LASTEXITCODE) { Write-Warning "$repo failed" } else { Write-Host "ok   $repo" }
}
