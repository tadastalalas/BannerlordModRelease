# Tells the Discord channel about a version that has just been published on Nexus: name, version, changelog, picture and link.
# The address of the webhook comes from the environment variable DISCORD_WEBHOOK. It is a secret: never print it.
# A problem here is only a warning, because the release itself is already out.
param(
    [Parameter(Mandatory)] [string]$Version,   # 1.5.7.3
    [Parameter(Mandatory)] [string]$PageUrl,   # ModuleUrl of the csproj
    [Parameter(Mandatory)] [string]$Folder     # the repository of the mod
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$maxLength = 3500   # Discord allows 4096
$green = 0x93c47d

if (-not $env:DISCORD_WEBHOOK) { Write-Host 'No secret DISCORD_WEBHOOK, so Discord gets no message.'; return }

# The part of the version as Discord shows it: "- " stays a point, an indented line becomes a point below it.
function Get-Changes {
    $isInside = $false
    foreach ($line in [IO.File]::ReadAllLines((Join-Path (Resolve-Path $Folder).Path '_Module\Changelog.txt'))) {
        if ($line -match '^\S+ v([\d.]+) ?:\s*$') { $isInside = $Matches[1] -eq $Version; continue }
        if (-not $isInside -or -not $line.Trim()) { continue }
        $text = ($line.Trim() -replace '^- ', '') -replace '([\\*_~`|])', '\$1'
        if ($line -match '^\s') { "  - $text" } else { "- $text" }
    }
}

try {
    if ($PageUrl -notmatch 'nexusmods\.com/([^/]+)/mods/(\d+)') { throw "Not a mod page on Nexus: $PageUrl" }
    $api = if ($env:NEXUSMODS_API_BASE) { $env:NEXUSMODS_API_BASE } else { 'https://api.nexusmods.com/v3' }   # another one only for tests
    $mod = (Invoke-RestMethod "$api/games/$($Matches[1])/mods/$($Matches[2])" -Headers @{ 'User-Agent' = 'mod-release-script' } -UseBasicParsing).data

    $shown = ''
    foreach ($line in Get-Changes) {
        if ($shown.Length + $line.Length -gt $maxLength) { $shown += "- ... and more on the mod page`n"; break }
        $shown += "$line`n"
    }

    $embed = @{
        title       = "$([Net.WebUtility]::HtmlDecode($mod.name)) $Version"
        url         = $PageUrl
        description = "$shown`n**[Download on Nexus Mods]($($PageUrl)?tab=files)**"
        color       = $green
        footer      = @{ text = "For game version $($Version -replace '\.\d+$', '')" }
    }
    if ($mod.primary_image.url) { $embed.image = @{ url = $mod.primary_image.url } }

    $body = @{ embeds = @($embed); allowed_mentions = @{ parse = @() } } | ConvertTo-Json -Depth 5 -Compress
    $null = Invoke-RestMethod $env:DISCORD_WEBHOOK -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json; charset=utf-8' -UseBasicParsing
    Write-Host 'Discord: message sent.'
}
catch { Write-Host "::warning::Discord got no message: $($_.Exception.Message.Replace($env:DISCORD_WEBHOOK, '...'))" }
