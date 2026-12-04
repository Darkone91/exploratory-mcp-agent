# Runs the exploratory agent against a practice site, or any URL you name.
#
#   .\tools\explore.ps1                        pick a site from a menu
#   .\tools\explore.ps1 -Url https://x.com     go straight to a URL
#   .\tools\explore.ps1 -Steps 25 -Headless    more budget, hidden window

param(
    [string]$Url,
    [int]$Steps = 15,
    [string]$Model = 'qwen2.5:14b',
    [switch]$Headless
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
Push-Location $repo

$sites = @(
    @{ Label = 'Buggy Cars Rating - deliberately buggy'; Url = 'https://buggy.justtestit.org/' }
    @{ Label = 'the-internet: broken images - known defect'; Url = 'https://the-internet.herokuapp.com/broken_images' }
    @{ Label = 'the-internet: homepage - 12 example pages'; Url = 'https://the-internet.herokuapp.com/' }
    @{ Label = 'SauceDemo - login and inventory'; Url = 'https://www.saucedemo.com/' }
    @{ Label = 'Practice Software Testing - shop'; Url = 'https://practicesoftwaretesting.com/' }
    @{ Label = 'My local app on port 3000'; Url = 'http://localhost:3000/' }
)

try {
    if (-not $Url) {
        Write-Host ''
        Write-Host 'Where should the agent explore?' -ForegroundColor Cyan
        for ($i = 0; $i -lt $sites.Count; $i++) {
            Write-Host ("  {0}. {1}" -f ($i + 1), $sites[$i].Label)
        }
        Write-Host ''
        $pick = Read-Host "Number (or paste a URL)"
        if ($pick -match '^\d+$' -and [int]$pick -ge 1 -and [int]$pick -le $sites.Count) {
            $Url = $sites[[int]$pick - 1].Url
        } else {
            $Url = $pick.Trim()
        }
    }

    if ($Url -notmatch '^https?://') {
        throw "Not a URL: $Url"
    }

    $npmArgs = @('start', '--', '--url', $Url, '--steps', "$Steps", '--model', $Model)
    if ($Headless) { $npmArgs += '--headless' }

    Write-Host ''
    Write-Host "Target   $Url" -ForegroundColor Green
    Write-Host "Budget   $Steps steps on $Model$(if ($Headless) { ', headless' })" -ForegroundColor DarkGray
    Write-Host ''

    & npm @npmArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $latest = Get-ChildItem (Join-Path $repo 'runs') -Directory |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1

    if ($latest) {
        Write-Host ''
        Write-Host "Artefacts in $($latest.FullName)" -ForegroundColor Cyan
        Write-Host 'Opening findings.md ...' -ForegroundColor DarkGray
        Start-Process (Join-Path $latest.FullName 'findings.md')
    }
}
finally {
    Pop-Location
}
