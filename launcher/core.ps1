# Wii Native: the logic behind the launcher's window.
#
# The window (WiiNative.ps1) is only knobs and buttons; everything that can be reasoned
# about on its own lives here, so tests/test-core.ps1 can check it without Windows Forms.
# Functions return values or throw with a sentence a player can read.

$script:RELEASE_API = 'https://api.github.com/repos/{0}/releases/latest'
$script:AGENT = 'WiiNative'

function Get-WiiNativeRoot {
    # Where installed games, downloads and the tiny state files live.
    if ($env:WII_NATIVE_ROOT) { return $env:WII_NATIVE_ROOT }
    return (Join-Path $env:LOCALAPPDATA 'WiiNative')
}

function Get-GameDir($Game) {
    return (Join-Path (Join-Path (Get-WiiNativeRoot) 'games') $Game.id)
}

function Read-Catalog([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { throw "No catalog at $Path" }
    $data = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    $problems = @(Get-CatalogErrors $data)
    if ($problems.Count -gt 0) { throw ('catalog.json: ' + ($problems -join '; ')) }
    return $data
}

function Get-CatalogErrors($Catalog) {
    # The catalog is the whole library: a broken entry is refused at the gate, not at Play.
    $errors = New-Object System.Collections.Generic.List[string]
    if (-not $Catalog.games -or @($Catalog.games).Count -eq 0) {
        $errors.Add('no games listed')
        return $errors
    }
    $seen = @{}
    foreach ($game in @($Catalog.games)) {
        if (-not $game.id) { $errors.Add('a game has no id'); continue }
        if ($seen.ContainsKey($game.id)) { $errors.Add("$($game.id) is listed twice") }
        $seen[$game.id] = $true
        if (-not $game.title) { $errors.Add("$($game.id) has no title") }
        if (-not $game.repo -or "$($game.repo)" -notmatch '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$') {
            $errors.Add("$($game.id) needs repo as owner/name")
        }
        if ($game.kind -notin @('zip', 'installer', 'page')) {
            $errors.Add("$($game.id) kind is zip, installer or page")
        }
        if ($game.kind -ne 'page' -and -not $game.asset) {
            $errors.Add("$($game.id) needs an asset pattern to download")
        }
        if ($game.kind -eq 'zip' -and -not $game.exe) {
            $errors.Add("$($game.id) needs the program's name to run it after unpacking")
        }
    }
    return $errors
}

function Select-Asset($Assets, [string]$Pattern, [string]$Exclude = '') {
    # GitHub hands the release's files back in upload order; the newest match wins, unless
    # the entry names a pattern to leave out (an add-on that also matches, say).
    foreach ($asset in @($Assets)) {
        if ($asset.name -like $Pattern -and (-not $Exclude -or $asset.name -notlike $Exclude)) { return $asset }
    }
    return $null
}

function Get-LatestRelease([string]$Repo) {
    $headers = @{ 'User-Agent' = $script:AGENT; 'Accept' = 'application/vnd.github+json' }
    if ($env:GH_TOKEN) { $headers['Authorization'] = "Bearer $($env:GH_TOKEN)" }
    $url = $script:RELEASE_API -f $Repo
    try {
        return Invoke-RestMethod -Uri $url -Headers $headers -UseBasicParsing -TimeoutSec 30
    } catch {
        throw "GitHub did not answer for $Repo ($($_.Exception.Message)). Check the connection, or try again in a minute."
    }
}

function Find-GameExe($Game, [string]$Dir) {
    # The program to start inside a game's folder. Top level first, then the archive's own subfolder.
    if (-not (Test-Path -LiteralPath $Dir)) { return $null }
    foreach ($pattern in @($Game.exe)) {
        $direct = Get-ChildItem -LiteralPath $Dir -Filter $pattern -File -ErrorAction SilentlyContinue |
            Sort-Object Length -Descending | Select-Object -First 1
        if ($direct) { return $direct.FullName }
        $nested = Get-ChildItem -LiteralPath $Dir -Filter $pattern -File -Recurse -ErrorAction SilentlyContinue |
            Sort-Object Length -Descending | Select-Object -First 1
        if ($nested) { return $nested.FullName }
    }
    return $null
}

function Test-GameReady($Game) {
    # True once there is a program to start in the game's folder.
    $dir = Get-GameDir $Game
    if ($Game.kind -eq 'zip') { return [bool](Find-GameExe $Game $dir) }
    if ($Game.kind -eq 'installer') { return (Test-Path -LiteralPath (Join-Path $dir '.installed')) }
    return $false
}

function Get-GameStatusText($Game) {
    if ($Game.kind -eq 'soon') { return 'no port yet' }
    if ($Game.kind -eq 'page') { return 'opens page' }
    if (Test-GameReady $Game) { return 'ready' }
    return 'not installed'
}

function Get-GameNotes($Game) {
    # The line under a game's blurb: its own notes, led by the disc reminder when it needs one.
    # A game whose download already carries the data (kind zip/installer, needsDisc false) gets
    # the notes alone.
    if ($Game.kind -eq 'soon') { return [string]$Game.notes }
    if ($Game.needsDisc) { return "You need your own disc image. $($Game.notes)" }
    return [string]$Game.notes
}

function Get-CacheDir($Game) {
    return (Join-Path (Join-Path (Get-WiiNativeRoot) 'cache') $Game.id)
}

function Find-PackFile([string]$Name, [string]$ScriptDir) {
    # The zip ships catalog.json and data/ beside WiiNative.ps1; the repo keeps them one
    # level up, next to launcher/. Both layouts work -- the first one found wins.
    foreach ($dir in @($ScriptDir, (Split-Path -Parent $ScriptDir))) {
        $path = Join-Path $dir $Name
        if (Test-Path -LiteralPath $path) { return $path }
    }
    return (Join-Path $ScriptDir $Name)
}

function Get-InstalledRelease($Game) {
    # The release tag an install came from, written at install time; nothing for a fresh folder.
    $marker = Join-Path (Get-GameDir $Game) '.release'
    if (-not (Test-Path -LiteralPath $marker)) { return $null }
    $tag = (Get-Content -LiteralPath $marker -TotalCount 1)
    if ($tag) { return $tag.Trim() }
    return $null
}

function Set-InstalledRelease($Game, [string]$Tag) {
    $dir = Get-GameDir $Game
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Set-Content -LiteralPath (Join-Path $dir '.release') -Value $Tag
}

function Test-UpdateAvailable($Game, [string]$LatestTag) {
    # Only an installed game can be out of date, and only when the tag moved.
    $have = Get-InstalledRelease $Game
    if (-not $have -or -not $LatestTag) { return $false }
    return ($have -ne $LatestTag)
}

# --- profile: XP, playtime, medals, save backups ---------------------------------------
#
# The profile lives in profile.json under the library root and is written after every
# change (that is the autosave): never hold more than one session's state in memory.

$script:LEVEL_STEP = 100   # XP for level 2; every level after costs 100 more than the last
$script:MEDALS = @(
    @{ id = 'first-step'; name = 'First Step'; hint = 'Play any game once' },
    @{ id = 'first-install'; name = 'Shelf Builder'; hint = 'Install a game' },
    @{ id = 'five-games'; name = 'Five-Timer'; hint = 'Play five different games' },
    @{ id = 'one-hour'; name = 'One Hour In'; hint = 'Play for an hour in total' },
    @{ id = 'ten-hours'; name = 'Marathoner'; hint = 'Ten hours in total' },
    @{ id = 'collector'; name = 'Collector'; hint = 'Have ten games installed' },
    @{ id = 'level-5'; name = 'Level Five'; hint = 'Reach level 5' },
    @{ id = 'level-10'; name = 'Level Ten'; hint = 'Reach level 10' }
)

function Get-ProfilePath {
    return (Join-Path (Get-WiiNativeRoot) 'profile.json')
}

function New-Profile {
    return @{ xp = 0; medals = @(); games = @{} }
}

function Read-Profile {
    $profile = New-Profile
    $path = Get-ProfilePath
    if (-not (Test-Path -LiteralPath $path)) { return $profile }
    try {
        $data = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($data.xp) { $profile.xp = [int]$data.xp }
        if ($data.medals) { $profile.medals = @($data.medals) }
        if ($data.games) {
            foreach ($p in $data.games.PSObject.Properties) {
                $profile.games[$p.Name] = @{
                    minutes = [double]$p.Value.minutes
                    sessions = [int]$p.Value.sessions
                    last = [string]$p.Value.last
                }
            }
        }
    } catch { }
    return $profile
}

function Save-Profile($Profile) {
    $path = Get-ProfilePath
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
    ($Profile | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $path -Encoding UTF8
}

function Get-LevelInfo([int]$Xp) {
    # Level 1 at 0 XP; level N costs 100 * (N - 1) more than the one before it.
    $level = 1
    $need = $script:LEVEL_STEP
    $spent = 0
    while ($Xp -ge $spent + $need -and $level -lt 999) {
        $spent += $need
        $level++
        $need += $script:LEVEL_STEP
    }
    return @{ Level = $level; Into = ($Xp - $spent); Needed = $need }
}

function Add-PlaySession($Profile, [string]$GameId, [int]$Seconds) {
    # One XP a minute, plus 25 the first time a game is booted. Returns the XP gained.
    if ($Seconds -lt 0) { $Seconds = 0 }
    $minutes = [math]::Round($Seconds / 60.0, 1)
    $isNew = -not $Profile.games.ContainsKey($GameId)
    $entry = @{ minutes = 0.0; sessions = 0; last = '' }
    if (-not $isNew) { $entry = $Profile.games[$GameId] }
    $entry.minutes = [math]::Round([double]$entry.minutes + $minutes, 1)
    $entry.sessions = [int]$entry.sessions + 1
    $entry.last = (Get-Date).ToString('yyyy-MM-dd HH:mm')
    $Profile.games[$GameId] = $entry
    $gain = [int][math]::Floor($minutes)
    if ($isNew) { $gain += 25 }
    $Profile.xp = [int]$Profile.xp + $gain
    return $gain
}

function Get-TotalMinutes($Profile) {
    $total = 0.0
    foreach ($g in $Profile.games.Values) { $total += [double]$g.minutes }
    return $total
}

function Get-EarnedMedals($Profile, [int]$InstalledCount) {
    # What the profile has earned by now; Add-Medals keeps only the ones not held yet.
    $earned = New-Object System.Collections.Generic.List[string]
    $played = $Profile.games.Count
    $total = Get-TotalMinutes $Profile
    if ($played -ge 1) { $earned.Add('first-step') }
    if ($InstalledCount -ge 1) { $earned.Add('first-install') }
    if ($played -ge 5) { $earned.Add('five-games') }
    if ($total -ge 60) { $earned.Add('one-hour') }
    if ($total -ge 600) { $earned.Add('ten-hours') }
    if ($InstalledCount -ge 10) { $earned.Add('collector') }
    $level = (Get-LevelInfo ([int]$Profile.xp)).Level
    if ($level -ge 5) { $earned.Add('level-5') }
    if ($level -ge 10) { $earned.Add('level-10') }
    return $earned
}

function Add-Medals($Profile, $Earned) {
    $added = New-Object System.Collections.Generic.List[string]
    foreach ($id in @($Earned)) {
        if ($Profile.medals -notcontains $id) {
            $Profile.medals += $id
            $added.Add($id)
        }
    }
    return $added
}

# --- save backups: after every session, keep the latest copies -------------------------

function Get-SaveFolders($Game) {
    # The names native ports use for their saves inside the game's folder.
    $dir = Get-GameDir $Game
    $found = New-Object System.Collections.Generic.List[string]
    if (-not (Test-Path -LiteralPath $dir)) { return $found }
    foreach ($name in @('saves', 'save', 'SaveData', 'userdata', 'savegames', 'Saves')) {
        $path = Join-Path $dir $name
        if (Test-Path -LiteralPath $path -PathType Container) { $found.Add($path) }
    }
    return $found
}

function Backup-GameSaves($Game, [int]$Keep = 5) {
    # Copies every save folder to backups\<id>\<stamp>; the newest $Keep are kept.
    $folders = Get-SaveFolders $Game
    if ($folders.Count -eq 0) { return $null }
    $root = Join-Path (Join-Path (Get-WiiNativeRoot) 'backups') $Game.id
    $dest = Join-Path $root ((Get-Date).ToString('yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    foreach ($folder in $folders) {
        Copy-Item -LiteralPath $folder -Destination $dest -Recurse -Force
    }
    $old = @(Get-ChildItem -LiteralPath $root -Directory | Sort-Object Name -Descending | Select-Object -Skip $Keep)
    foreach ($d in $old) { Remove-Item -LiteralPath $d.FullName -Recurse -Force }
    return $dest
}

function Get-GameBackups($Game) {
    # Every backup stamp of a game, newest first.
    $root = Join-Path (Join-Path (Get-WiiNativeRoot) 'backups') $Game.id
    if (-not (Test-Path -LiteralPath $root)) { return @() }
    return @(Get-ChildItem -LiteralPath $root -Directory | Sort-Object Name -Descending)
}

function Restore-GameBackup($Game, [string]$BackupDir) {
    # Copies a backup's folders back over the game's own; the current saves are backed up
    # first, so a restore can never be the thing that loses a save.
    if (-not (Test-Path -LiteralPath $BackupDir)) { throw "No backup at $BackupDir" }
    $safety = Backup-GameSaves $Game
    $dir = Get-GameDir $Game
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    foreach ($folder in @(Get-ChildItem -LiteralPath $BackupDir -Directory)) {
        Copy-Item -LiteralPath $folder.FullName -Destination $dir -Recurse -Force
    }
    return $safety
}

# --- the whole Wii library: every title GameDB knows -----------------------------------

function Read-WiiTitles([string]$Path) {
    # Wii.titles.json from GameDB-Wii: serial -> title. Returned as unique titles.
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    $map = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    $seen = @{}
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($p in $map.PSObject.Properties) {
        $title = ([string]$p.Value).Trim()
        if (-not $title -or $seen.ContainsKey($title.ToLower())) { continue }
        $seen[$title.ToLower()] = $true
        $out.Add($title)
    }
    return $out
}

function Get-WholeLibrary($Catalog, $Titles) {
    # The catalog's native ports first, then every other Wii title with no port yet, A to Z.
    $known = @{}
    foreach ($g in @($Catalog.games)) { $known[$g.title.ToLower()] = $true }
    $all = New-Object System.Collections.Generic.List[object]
    foreach ($g in @($Catalog.games)) { $all.Add($g) }
    $extras = New-Object System.Collections.Generic.List[string]
    foreach ($t in @($Titles)) {
        if ($known.ContainsKey($t.ToLower())) { continue }
        $extras.Add($t)
    }
    foreach ($t in @($extras | Sort-Object)) {
        $all.Add([pscustomobject]@{
            id = 'wii:' + $t; title = $t; year = ''; players = ''; engine = 'no native port yet'
            repo = ''; kind = 'soon'; asset = ''; exe = @(); needsDisc = $true
            blurb = "No native PC port of this game exists in the catalog yet. The $($known.Count) ports are what runs natively today; add one here when a project ships."
            notes = 'Listed from the full Wii library (GameDB-Wii).'
        })
    }
    return $all
}

function Get-LibraryCount($Catalog, $Titles) {
    # How many rows the whole library really has: the catalog's ports plus every title
    # no port covers yet, counted once each. The header and the checkbox say this number.
    $known = @{}
    foreach ($g in @($Catalog.games)) { $known["$($g.title)".Trim().ToLower()] = $true }
    $extra = 0
    foreach ($t in @($Titles)) {
        $key = "$t".Trim().ToLower()
        if (-not $key -or $known.ContainsKey($key)) { continue }
        $known[$key] = $true
        $extra++
    }
    return @($Catalog.games).Count + $extra
}

# --- settings: the window remembers how it was left -----------------------------------
#
# settings.json sits beside profile.json: the whole-library checkbox, the game that was
# picked, and the window's size. Written when the window closes; a missing or broken file
# just means the defaults.

function Get-SettingsPath {
    return (Join-Path (Get-WiiNativeRoot) 'settings.json')
}

function New-Settings {
    return @{ wholeLibrary = $false; lastGame = ''; width = 0; height = 0 }
}

function Read-Settings {
    $settings = New-Settings
    $path = Get-SettingsPath
    if (-not (Test-Path -LiteralPath $path)) { return $settings }
    try {
        $data = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        $settings.wholeLibrary = [bool]$data.wholeLibrary
        $settings.lastGame = [string]$data.lastGame
        if ($data.width) { $settings.width = [int]$data.width }
        if ($data.height) { $settings.height = [int]$data.height }
    } catch { }
    return $settings
}

function Save-Settings($Settings) {
    $path = Get-SettingsPath
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
    ($Settings | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $path -Encoding UTF8
}

function Format-Size([long]$Bytes) {
    # A download's size in the words a person reads: "182 MB", "1.6 GB".
    if ($Bytes -ge 1GB) { return ('{0:0.0} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ('{0:0} MB' -f [math]::Round($Bytes / 1MB)) }
    if ($Bytes -ge 1KB) { return ('{0:0} KB' -f [math]::Round($Bytes / 1KB)) }
    return "$Bytes B"
}
