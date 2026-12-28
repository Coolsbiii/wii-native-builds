# What CI and a bad day both run: the catalog must be sound, the asset picker must pick
# the right file out of a release, and a game only counts as ready when its program is
# really in its folder. No window, no network.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'launcher/core.ps1')

$script:failed = 0
function Check([string]$what, [bool]$ok) {
    if ($ok) { Write-Host "ok   $what" }
    else { Write-Host "FAIL $what"; $script:failed++ }
}

# --- the catalog itself -------------------------------------------------------------
$catalog = Read-Catalog (Join-Path $root 'catalog.json')
$games = @($catalog.games)
Check 'catalog loads and lists games' ($games.Count -ge 32)
Check 'every game has a title and a repo' (@($games | Where-Object { -not $_.title -or -not $_.repo }).Count -eq 0)
Check 'ids are unique' (@($games | Group-Object id | Where-Object Count -gt 1).Count -eq 0)

$broken = [pscustomobject]@{
    games = @(
        [pscustomobject]@{ id = 'A'; title = 'A'; repo = 'not a repo'; kind = 'zip'; asset = ''; exe = '' },
        [pscustomobject]@{ id = 'A'; title = 'A'; repo = 'o/n'; kind = 'weird'; asset = 'x'; exe = 'x.exe' }
    )
}
$problems = @(Get-CatalogErrors $broken)
Check 'a broken catalog is refused' ($problems.Count -ge 4)
Check 'an empty catalog is refused' (@(Get-CatalogErrors ([pscustomobject]@{ games = @() })).Count -ge 1)

# --- picking the right file out of a release ----------------------------------------
$assets = @(
    [pscustomobject]@{ name = 'Thing-v1-Linux.tar.gz'; size = 10; browser_download_url = 'u1' },
    [pscustomobject]@{ name = 'Thing-v1-Windows.zip'; size = 20; browser_download_url = 'u2' }
)
Check 'the Windows zip is picked' ((Select-Asset $assets '*-Windows.zip').name -eq 'Thing-v1-Windows.zip')
Check 'a pattern matching nothing gives null' ($null -eq (Select-Asset $assets '*-macOS.dmg'))
Check 'the newest shape of the name still matches' ((Select-Asset @([pscustomobject]@{ name = 'x-win64.zip' }) '*-win64.zip').name -eq 'x-win64.zip')
$withAddon = @(
    [pscustomobject]@{ name = 'Game-v1-Trilogy-addon-win64.zip' },
    [pscustomobject]@{ name = 'Game-v1-win64.zip' }
)
Check 'an add-on is left out when the entry says so' ((Select-Asset $withAddon 'Game-*-win64.zip' '*Trilogy*').name -eq 'Game-v1-win64.zip')

# --- what counts as installed -------------------------------------------------------
$env:WII_NATIVE_ROOT = Join-Path ([IO.Path]::GetTempPath()) ('wiinative-test-' + [Guid]::NewGuid().ToString('N'))
try {
    $zipGame = [pscustomobject]@{ id = 'ZZZ'; kind = 'zip'; exe = @('Game.exe'); repo = 'o/n'; title = 'T' }
    Check 'a fresh machine has the game not installed' (-not (Test-GameReady $zipGame))
    Check 'and says so' ((Get-GameStatusText $zipGame) -eq 'not installed')

    $dir = Get-GameDir $zipGame
    New-Item -ItemType Directory -Force -Path (Join-Path $dir 'bin') | Out-Null
    Set-Content -LiteralPath (Join-Path $dir 'bin/Game.exe') -Value 'MZ'
    Check 'the exe in a subfolder is found' ($null -ne (Find-GameExe $zipGame $dir))
    Check 'and the game is ready' (Test-GameReady $zipGame)
    Check 'status says ready' ((Get-GameStatusText $zipGame) -eq 'ready')

    $missing = [pscustomobject]@{ id = 'YYY'; kind = 'zip'; exe = @('Nope.exe'); repo = 'o/n'; title = 'T' }
    Check 'an empty folder is not ready' (-not (Test-GameReady $missing))

    $setupGame = [pscustomobject]@{ id = 'XXX'; kind = 'installer'; exe = @('Setup.exe'); repo = 'o/n'; title = 'T' }
    New-Item -ItemType Directory -Force -Path (Get-GameDir $setupGame) | Out-Null
    Check 'an installer game is not ready before its setup ran' (-not (Test-GameReady $setupGame))
    Set-Content -LiteralPath (Join-Path (Get-GameDir $setupGame) '.installed') -Value 'yes'
    Check 'the setup marker makes it ready' (Test-GameReady $setupGame)

    $pageGame = [pscustomobject]@{ id = 'WWW'; kind = 'page'; repo = 'o/n'; title = 'T' }
    Check 'a page-only game says so' ((Get-GameStatusText $pageGame) -eq 'opens page')

    Check 'a fresh game has no release tag' ($null -eq (Get-InstalledRelease $zipGame))
    Check 'and no update shows' (-not (Test-UpdateAvailable $zipGame 'v2'))
    Set-InstalledRelease $zipGame 'v1.0'
    Check 'the installed tag comes back' ((Get-InstalledRelease $zipGame) -eq 'v1.0')
    Check 'same tag is not an update' (-not (Test-UpdateAvailable $zipGame 'v1.0'))
    Check 'a newer tag is an update' (Test-UpdateAvailable $zipGame 'v1.1')
    Check 'no latest tag is never an update' (-not (Test-UpdateAvailable $zipGame $null))

    # profile: levels, xp, autosave
    Check 'level 1 at zero xp' ((Get-LevelInfo 0).Level -eq 1)
    Check 'level 2 at 100 xp' ((Get-LevelInfo 100).Level -eq 2)
    Check 'level 3 at 300 xp' ((Get-LevelInfo 300).Level -eq 3)
    Check 'level 3 at 599 xp' ((Get-LevelInfo 599).Level -eq 3)
    Check 'level 4 at 600 xp' ((Get-LevelInfo 600).Level -eq 4)

    $p = New-Profile
    Check 'first boot of a game pays 25 xp plus its minutes' ((Add-PlaySession $p 'AAA' 90) -eq 26)
    Check 'a second boot pays the minutes only' ((Add-PlaySession $p 'AAA' 120) -eq 2)
    Check 'playtime adds up' ([double]$p.games['AAA'].minutes -eq 3.5)
    Check 'sessions count' ($p.games['AAA'].sessions -eq 2)
    Save-Profile $p
    $back = Read-Profile
    Check 'the profile comes back from disk' ($back.xp -eq $p.xp -and $back.games['AAA'].sessions -eq 2)

    $earned = @(Get-EarnedMedals $p 1)
    Check 'first play and first install medals' (($earned -contains 'first-step') -and ($earned -contains 'first-install'))
    Check 'no marathon medal yet' (-not ($earned -contains 'one-hour'))
    $added = @(Add-Medals $p $earned)
    Check 'medals land once' ($added.Count -ge 2 -and @(Add-Medals $p $earned).Count -eq 0)

    # save backups
    $saveGame = [pscustomobject]@{ id = 'BAK'; kind = 'zip'; exe = @('x.exe'); repo = 'o/n'; title = 'B' }
    New-Item -ItemType Directory -Force -Path (Join-Path (Get-GameDir $saveGame) 'saves') | Out-Null
    Set-Content -LiteralPath (Join-Path (Get-GameDir $saveGame) 'saves/slot1.sav') -Value 'data'
    $where = Backup-GameSaves $saveGame
    Check 'a save folder is backed up' ([bool]($where -and (Test-Path -LiteralPath (Join-Path $where 'saves/slot1.sav'))))
    $none = [pscustomobject]@{ id = 'NOSAVE'; kind = 'zip'; exe = @('x.exe'); repo = 'o/n'; title = 'N' }
    Check 'no save folder means no backup' ($null -eq (Backup-GameSaves $none))

    Set-Content -LiteralPath (Join-Path (Get-GameDir $saveGame) 'saves/slot1.sav') -Value 'changed'
    $stamps = @(Get-GameBackups $saveGame)
    Check 'the backup is listed' ($stamps.Count -ge 1)
    $null = Restore-GameBackup $saveGame $stamps[0].FullName
    $restored = (Get-Content -LiteralPath (Join-Path (Get-GameDir $saveGame) 'saves/slot1.sav') -Raw).Trim()
    Check 'restoring puts the old save back' ($restored -eq 'data')

    # whole library: every Wii title has a row, the catalog keeps its ports
    $titles = @('Super Mario Galaxy', 'Wii Sports', 'Some Game Nobody Ported')
    $all = @(Get-WholeLibrary $catalog $titles)
    Check 'the whole library holds the ports first' ($all[0].kind -ne 'soon')
    Check 'a ported title is not listed twice' (@($all | Where-Object { $_.title -eq 'Super Mario Galaxy' }).Count -eq 1)
    Check 'an unported title is in there, marked soon' (@($all | Where-Object { $_.title -eq 'Some Game Nobody Ported' -and $_.kind -eq 'soon' }).Count -eq 1)
    Check 'whole library is bigger than the catalog' ($all.Count -eq $games.Count + 2)
    Check 'a soon game says no port yet' ((Get-GameStatusText ($all | Where-Object { $_.kind -eq 'soon' } | Select-Object -First 1)) -eq 'no port yet')

    # the notes line: disc reminder only when the game really needs a disc
    Check 'a disc game leads with the disc reminder' ((Get-GameNotes ([pscustomobject]@{ kind = 'zip'; needsDisc = $true; notes = 'Bring it.' })) -eq 'You need your own disc image. Bring it.')
    Check 'a game that ships its data has no disc reminder' ((Get-GameNotes ([pscustomobject]@{ kind = 'zip'; needsDisc = $false; notes = 'No disc needed: the download is the game.' })) -eq 'No disc needed: the download is the game.')
    Check 'a soon row shows its own note' ((Get-GameNotes ([pscustomobject]@{ kind = 'soon'; needsDisc = $true; notes = 'Listed from the library.' })) -eq 'Listed from the library.')

    $sortedSoon = @(Get-WholeLibrary $catalog @('Zelda Thing', 'Crash Thing', 'Mario Thing') | Where-Object { $_.kind -eq 'soon' } | ForEach-Object { $_.title })
    Check 'unported titles come out A to Z' (($sortedSoon -join ',') -eq 'Crash Thing,Mario Thing,Zelda Thing')

    # the count the header shows: ports plus unported titles, nothing counted twice
    Check 'the library count adds the unported titles' ((Get-LibraryCount $catalog $titles) -eq $games.Count + 2)
    Check 'a title listed twice is counted once' ((Get-LibraryCount $catalog @('Some Game Nobody Ported', 'Some Game Nobody Ported')) -eq $games.Count + 1)
    Check 'a ported title is not counted again' ((Get-LibraryCount $catalog @('Super Mario Galaxy')) -eq $games.Count)

    # settings: the window remembers the checkbox, the picked game and its size
    $fresh = Read-Settings
    Check 'a machine with no settings gets the defaults' (-not $fresh.wholeLibrary -and $fresh.lastGame -eq '' -and $fresh.width -eq 0)
    $fresh.wholeLibrary = $true
    $fresh.lastGame = 'RMGE'
    $fresh.width = 1200
    $fresh.height = 800
    Save-Settings $fresh
    $backSettings = Read-Settings
    Check 'settings come back from disk' ($backSettings.wholeLibrary -and $backSettings.lastGame -eq 'RMGE' -and $backSettings.width -eq 1200 -and $backSettings.height -eq 800)
    Set-Content -LiteralPath (Get-SettingsPath) -Value 'not json at all'
    $broken = Read-Settings
    Check 'broken settings fall back to the defaults' (-not $broken.wholeLibrary -and $broken.width -eq 0)

    Check 'sizes read like a person says them' ((Format-Size 182452224) -eq '174 MB' -and (Format-Size 1610612736) -eq '1.5 GB' -and (Format-Size 4096) -eq '4 KB')

    # pack layout: the zip has catalog.json beside the script, the repo one level up
    $packRoot = Join-Path ([IO.Path]::GetTempPath()) ('wiinative-pack-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path (Join-Path $packRoot 'launcher') | Out-Null
    Set-Content -LiteralPath (Join-Path $packRoot 'catalog.json') -Value '{}'
    Check 'the repo layout finds the catalog one level up' ((Find-PackFile 'catalog.json' (Join-Path $packRoot 'launcher')) -eq (Join-Path $packRoot 'catalog.json'))
    $flatRoot = Join-Path $packRoot 'WiiNative'
    New-Item -ItemType Directory -Force -Path $flatRoot | Out-Null
    Set-Content -LiteralPath (Join-Path $flatRoot 'catalog.json') -Value '{}'
    Check 'the zip layout finds the catalog beside the script' ((Find-PackFile 'catalog.json' $flatRoot) -eq (Join-Path $flatRoot 'catalog.json'))
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $packRoot
} finally {
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $env:WII_NATIVE_ROOT
}

Write-Host ''
if ($script:failed -gt 0) {
    Write-Host "$($script:failed) check(s) failed"
    exit 1
}
Write-Host 'all checks passed'
