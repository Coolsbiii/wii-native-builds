# Against the real world: every game in the catalog that downloads from GitHub must still
# have a file matching its asset pattern in its latest release. A project that renames its
# zip, or deletes a release, breaks the launcher for that game -- this catches it.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'launcher/core.ps1')
$catalog = Read-Catalog (Join-Path $root 'catalog.json')

$failed = 0
$checked = 0
foreach ($game in @($catalog.games)) {
    if ($game.kind -eq 'page') { continue }
    $checked++
    try {
        $release = Get-LatestRelease $game.repo
        $asset = Select-Asset $release.assets $game.asset $game.exclude
        if ($asset) {
            Write-Host ("ok   {0,-6} {1} -> {2} ({3} MB)" -f $game.id, $game.title, $asset.name, [int]($asset.size / 1MB))
        } else {
            Write-Host ("FAIL {0,-6} {1}: no asset matches '{2}' in {3}" -f $game.id, $game.title, $game.asset, $game.repo)
            $failed++
        }
    } catch {
        Write-Host ("FAIL {0,-6} {1}: {2}" -f $game.id, $game.title, $_.Exception.Message)
        $failed++
    }
    Start-Sleep -Milliseconds 300
}
Write-Host ''
if ($checked -eq 0) { Write-Host 'no downloadable games in the catalog'; exit 1 }
if ($failed -gt 0) { Write-Host "$failed of $checked game(s) broken"; exit 1 }
Write-Host "all $checked downloads still there"
