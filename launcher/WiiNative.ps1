# Wii Native: the launcher window.
#
#   WiiNative.bat            (or: powershell -File launcher\WiiNative.ps1)
#
# Every game in catalog.json runs natively on the PC: the game's own code recompiled or
# decompiled to native code, no emulator. Install fetches the project's Windows release
# from GitHub into %LOCALAPPDATA%\WiiNative\games\<id>, Play starts it, and your disc
# image is asked for by the game itself on its first start.
#
# Around that: a profile that autosaves after every change (XP, levels, playtime, medals),
# and a save backup after every session. The whole Wii library (GameDB-Wii) is searchable
# behind a checkbox, so every title has a row even when its port doesn't exist yet.
#
#   WiiNative.bat                     the window
#   WiiNative.ps1 -SelfTest           headless startup check for CI: builds the window,
#                                     fills the list, prints what it got, exits 0
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'dialogs.ps1')

function New-Button([string]$Caption, [bool]$Primary) {
    # $Caption, not $Text: PowerShell names are case-insensitive and $text is the colour.
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Caption
    $b.AutoSize = $true
    $b.MinimumSize = New-Object System.Drawing.Size -ArgumentList 104, 36
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderSize = 1
    $b.FlatAppearance.BorderColor = $line
    if ($Primary) {
        $b.BackColor = $accent
        $b.ForeColor = [System.Drawing.Color]::White
    } else {
        $b.BackColor = $panelBg
        $b.ForeColor = $text
    }
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    return $b
}

# The colours: a dark bench, one accent for the thing you press most (Play).
$bg = [System.Drawing.Color]::FromArgb(14, 14, 20)
$panelBg = [System.Drawing.Color]::FromArgb(22, 22, 31)
$text = [System.Drawing.Color]::FromArgb(232, 232, 239)
$dim = [System.Drawing.Color]::FromArgb(139, 139, 153)
$accent = [System.Drawing.Color]::FromArgb(108, 123, 255)
$line = [System.Drawing.Color]::FromArgb(42, 42, 56)

$repoRoot = Split-Path -Parent $PSScriptRoot
try {
    $catalog = Read-Catalog (Find-PackFile 'catalog.json' $PSScriptRoot)
} catch {
    if ($SelfTest) { Write-Host "selftest FAILED: $($_.Exception.Message)"; exit 1 }
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Wii Native') | Out-Null
    exit 1
}
$games = @($catalog.games)
$titles = @(Read-WiiTitles (Find-PackFile 'data/wii-titles.json' $PSScriptRoot))
$libraryCount = Get-LibraryCount $catalog $titles
$updates = @{}   # game id -> the newer tag Check updates found

$profile = Read-Profile
$settings = Read-Settings
$script:sessions = New-Object System.Collections.ArrayList   # every game running right now
$script:readyCount = 0
$script:sortColumn = -1        # -1 keeps the catalog's own order: the good ones first
$script:sortAscending = $true
$script:startupPick = [string]$settings.lastGame

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Wii Native -- Wii games that run natively on PC'
$form.Size = New-Object System.Drawing.Size -ArgumentList 1120, 680
$form.MinimumSize = New-Object System.Drawing.Size -ArgumentList 940, 560
if ($settings.width -ge 940 -and $settings.height -ge 560) {
    $form.Size = New-Object System.Drawing.Size -ArgumentList ([int]$settings.width), ([int]$settings.height)
}
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font -ArgumentList 'Segoe UI', 10
$form.BackColor = $bg
$form.ForeColor = $text

# --- top: the masthead ----------------------------------------------------------------
$header = New-Object System.Windows.Forms.Panel
$header.Dock = 'Top'
$header.Height = 70
$header.BackColor = $bg

$brand = New-Object System.Windows.Forms.Label
$brand.Text = 'Wii Native'
$brand.Font = New-Object System.Drawing.Font -ArgumentList 'Segoe UI', 20, ([System.Drawing.FontStyle]::Bold)
$brand.ForeColor = $text
$brand.BackColor = [System.Drawing.Color]::Transparent
$brand.AutoSize = $true
$brand.Location = New-Object System.Drawing.Point -ArgumentList 18, 8

$tagline = New-Object System.Windows.Forms.Label
$tagline.Text = "$($games.Count) native ports -- $libraryCount Wii titles in the library. You bring your own disc image."
$tagline.ForeColor = $dim
$tagline.BackColor = [System.Drawing.Color]::Transparent
$tagline.AutoSize = $true
$tagline.Location = New-Object System.Drawing.Point -ArgumentList 20, 42

$profileLabel = New-Object System.Windows.Forms.Label
$profileLabel.ForeColor = $accent
$profileLabel.BackColor = [System.Drawing.Color]::Transparent
$profileLabel.AutoSize = $true
$profileLabel.Anchor = 'Top, Right'
$profileLabel.Location = New-Object System.Drawing.Point -ArgumentList 780, 20
$profileButton = New-Button 'Profile' $false
$profileButton.Anchor = 'Top, Right'
$profileButton.MinimumSize = New-Object System.Drawing.Size -ArgumentList 86, 30
$profileButton.Location = New-Object System.Drawing.Point -ArgumentList 990, 16
$header.Controls.AddRange(@($brand, $tagline, $profileLabel, $profileButton))

# --- left: filter + whole library + list ----------------------------------------------
$left = New-Object System.Windows.Forms.Panel
$left.Dock = 'Left'
$left.Width = 380
$left.BackColor = $panelBg
$left.Padding = New-Object System.Windows.Forms.Padding -ArgumentList 8

$filter = New-Object System.Windows.Forms.TextBox
$filter.Dock = 'Top'
$filter.BackColor = $bg
$filter.ForeColor = $text
$filter.BorderStyle = 'FixedSingle'

$allBox = New-Object System.Windows.Forms.CheckBox
$allBox.Text = "Whole Wii library ($($libraryCount - $games.Count) more titles)"
$allBox.Dock = 'Top'
$allBox.BackColor = $panelBg
$allBox.ForeColor = $dim
$allBox.Height = 26

$installedBox = New-Object System.Windows.Forms.CheckBox
$installedBox.Text = 'Installed only'
$installedBox.Dock = 'Top'
$installedBox.BackColor = $panelBg
$installedBox.ForeColor = $dim
$installedBox.Height = 26

$list = New-Object System.Windows.Forms.ListView
$list.View = 'Details'
$list.FullRowSelect = $true
$list.HideSelection = $false
$list.MultiSelect = $false
$list.Dock = 'Fill'
$list.BackColor = $panelBg
$list.ForeColor = $text
$list.BorderStyle = 'FixedSingle'
[void]$list.Columns.Add('Game', 240)
[void]$list.Columns.Add('Year', 52)
[void]$list.Columns.Add('Ready', 74)

# Docked children lay out in reverse add order: the fill first, then the top strips.
$left.Controls.Add($list)
$left.Controls.Add($allBox)
$left.Controls.Add($installedBox)
$left.Controls.Add($filter)

# --- right: the picked game -----------------------------------------------------------
$panel = New-Object System.Windows.Forms.Panel
$panel.Dock = 'Fill'
$panel.BackColor = $bg

$title = New-Object System.Windows.Forms.Label
$title.Font = New-Object System.Drawing.Font -ArgumentList 'Segoe UI', 17, ([System.Drawing.FontStyle]::Bold)
$title.ForeColor = $text
$title.AutoSize = $true
$title.Location = New-Object System.Drawing.Point -ArgumentList 22, 16

$meta = New-Object System.Windows.Forms.Label
$meta.AutoSize = $true
$meta.ForeColor = $dim
$meta.Location = New-Object System.Drawing.Point -ArgumentList 24, 54

$blurb = New-Object System.Windows.Forms.Label
$blurb.Location = New-Object System.Drawing.Point -ArgumentList 24, 90
$blurb.Size = New-Object System.Drawing.Size -ArgumentList 680, 92
$blurb.ForeColor = $text

$notes = New-Object System.Windows.Forms.Label
$notes.Location = New-Object System.Drawing.Point -ArgumentList 24, 192
$notes.Size = New-Object System.Drawing.Size -ArgumentList 680, 72
$notes.ForeColor = $dim

$playedLine = New-Object System.Windows.Forms.Label
$playedLine.Location = New-Object System.Drawing.Point -ArgumentList 24, 268
$playedLine.Size = New-Object System.Drawing.Size -ArgumentList 680, 24
$playedLine.ForeColor = $accent

$buttons = New-Object System.Windows.Forms.FlowLayoutPanel
$buttons.AutoSize = $true
$buttons.Location = New-Object System.Drawing.Point -ArgumentList 20, 320

$playButton = New-Button 'Play' $true
$installButton = New-Button 'Install' $false
$folderButton = New-Button 'Folder' $false
$pageButton = New-Button 'Project page' $false
$checkButton = New-Button 'Check updates' $false
$removeButton = New-Button 'Remove' $false
$backupButton = New-Button 'Backups' $false
$buttons.Controls.AddRange(@($playButton, $installButton, $folderButton, $pageButton, $backupButton, $checkButton, $removeButton))

$status = New-Object System.Windows.Forms.Label
$status.Dock = 'Bottom'
$status.Height = 30
$status.BackColor = $panelBg
$status.ForeColor = $dim
$status.TextAlign = 'MiddleLeft'
$status.Padding = New-Object System.Windows.Forms.Padding -ArgumentList 12, 0, 0, 0
$status.Text = 'Pick a game.'

$panel.Controls.AddRange(@($title, $meta, $blurb, $notes, $playedLine, $buttons))
$form.Controls.Add($panel)
$form.Controls.Add($left)
$form.Controls.Add($status)
$form.Controls.Add($header)

function Set-Status([string]$s) {
    $status.Text = $s
    [System.Windows.Forms.Application]::DoEvents()
}

function Selected-Game {
    if ($list.SelectedItems.Count -eq 0) { return $null }
    return $list.SelectedItems[0].Tag
}

function Update-ProfileLabel {
    $info = Get-LevelInfo ([int]$profile.xp)
    $profileLabel.Text = ("Lv {0}  -  {1} XP  -  {2}/{3} medals" -f $info.Level, [int]$profile.xp, @($profile.medals).Count, $script:MEDALS.Count)
}

function Sync-Profile {
    # Awards what is due, writes profile.json (the autosave), refreshes the header.
    $script:readyCount = @($games | Where-Object { $_.kind -ne 'soon' -and (Test-GameReady $_) }).Count
    $new = @(Add-Medals $profile (Get-EarnedMedals $profile $script:readyCount))
    Save-Profile $profile
    Update-ProfileLabel
    return $new
}

function Announce-Medals($NewMedals) {
    if (@($NewMedals).Count -eq 0) { return }
    $names = @()
    foreach ($id in @($NewMedals)) {
        $medal = $script:MEDALS | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($medal) { $names += "  $($medal.name) -- $($medal.hint)" }
    }
    if ($names.Count -gt 0) {
        [System.Windows.Forms.MessageBox]::Show($form, "Medal earned:`r`n" + ($names -join "`r`n"), 'Wii Native') | Out-Null
    }
}

function Show-Game($game) {
    if (-not $game) {
        $title.Text = ''
        $meta.Text = ''
        $blurb.Text = ''
        $notes.Text = ''
        $playedLine.Text = ''
        return
    }
    $title.Text = $game.title
    if ($game.kind -eq 'soon') {
        $meta.Text = "Not in the catalog yet -- $($game.engine)"
        $blurb.Text = $game.blurb
        $notes.Text = $game.notes
        $playedLine.Text = ''
        $playButton.Enabled = $false
        $installButton.Enabled = $false
        $backupButton.Enabled = $false
        $folderButton.Enabled = $false
        $installButton.Text = 'No port yet'
        Set-Status "$($game.title): no native port yet"
        return
    }
    $meta.Text = "$($game.year)  -  $($game.players) player(s)  -  $($game.engine)  -  github.com/$($game.repo)"
    $blurb.Text = $game.blurb
    $notes.Text = Get-GameNotes $game
    if ($profile.games.ContainsKey($game.id)) {
        $entry = $profile.games[$game.id]
        $playedLine.Text = ("Played {0} min in {1} session(s) -- last {2}" -f [int][double]$entry.minutes, [int]$entry.sessions, $entry.last)
    } else {
        $playedLine.Text = ''
    }
    $playButton.Enabled = ($game.kind -eq 'page') -or (Test-GameReady $game)
    $installButton.Enabled = $true
    $backupButton.Enabled = ($game.kind -ne 'page')
    $folderButton.Enabled = ($game.kind -ne 'page')
    $installButton.Text = if ($game.kind -eq 'page') { 'Open project' } elseif ($updates.ContainsKey($game.id)) { 'Update' } else { 'Install' }
    Set-Status "$($game.title): $(Get-GameStatusText $game)"
}

function Get-RowStatus($game) {
    if ($updates.ContainsKey($game.id)) { return "update $($updates[$game.id])" }
    return (Get-GameStatusText $game)
}

function Restore-Selection {
    $wanted = $false
    if ($list.SelectedItems.Count -gt 0) { $wanted = $list.SelectedItems[0].Tag.id }
    if (-not $wanted -and $script:startupPick) {
        $wanted = $script:startupPick
        $script:startupPick = $null
    }
    $needle = $filter.Text.Trim()
    $pool = $games
    if ($allBox.Checked) { $pool = @(Get-WholeLibrary $catalog $titles) }
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($game in $pool) {
        if ($needle -and $game.title -notlike "*$needle*") { continue }
        $yearText = if ($game.year) { [string]$game.year } else { '' }
        $yearNum = if ($game.year) { [int]$game.year } else { 0 }
        $rowStatus = Get-RowStatus $game
        if ($installedBox.Checked -and $rowStatus -notlike 'ready*' -and $rowStatus -notlike 'update*') { continue }
        $rows.Add([pscustomobject]@{ Game = $game; Year = $yearText; YearNum = $yearNum; Status = $rowStatus })
    }
    if ($script:sortColumn -ge 0) {
        # A column header was clicked: sort on it, title breaking ties, direction toggled.
        switch ($script:sortColumn) {
            0 { $rows = @($rows | Sort-Object @{ Expression = { $_.Game.title.ToLower() } }) }
            1 { $rows = @($rows | Sort-Object YearNum, @{ Expression = { $_.Game.title.ToLower() } }) }
            2 { $rows = @($rows | Sort-Object @{ Expression = { $_.Status } }, @{ Expression = { $_.Game.title.ToLower() } }) }
        }
        if (-not $script:sortAscending) { [array]::Reverse($rows) }
    }
    $list.BeginUpdate()
    $list.Items.Clear()
    foreach ($row in $rows) {
        $item = New-Object System.Windows.Forms.ListViewItem -ArgumentList $row.Game.title
        [void]$item.SubItems.Add($row.Year)
        [void]$item.SubItems.Add($row.Status)
        $item.Tag = $row.Game
        [void]$list.Items.Add($item)
    }
    $list.EndUpdate()
    if ($list.Items.Count -eq 0) { Show-Game $null; return }
    $pick = $list.Items[0]
    if ($wanted) {
        foreach ($item in $list.Items) { if ($item.Tag.id -eq $wanted) { $pick = $item } }
    }
    $pick.Selected = $true
    Show-Game $pick.Tag
}

function Save-Url([string]$Url, [string]$Dest, [long]$Size) {
    # Streamed, so a 300 MB release shows progress and the window keeps drawing.
    $request = [System.Net.HttpWebRequest]::Create($Url)
    $request.UserAgent = 'WiiNative'
    $response = $request.GetResponse()
    $stream = $response.GetResponseStream()
    $file = [System.IO.File]::Create($Dest)
    try {
        $buffer = New-Object byte[] 1048576
        $done = 0L
        while (($read = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            $file.Write($buffer, 0, $read)
            $done += $read
            if ($Size -gt 0) {
                Set-Status ('Downloading {0} -- {1}% of {2} MB' -f [IO.Path]::GetFileName($Dest), [int](100 * $done / $Size), [int]($Size / 1MB))
            }
        }
    } finally {
        $file.Close()
        $stream.Close()
        $response.Close()
    }
}

function Install-Game($game) {
    if ($game.kind -eq 'page') {
        Start-Process "https://github.com/$($game.repo)"
        Set-Status "Opened $($game.repo) in your browser."
        return
    }
    $cache = Get-CacheDir $game
    New-Item -ItemType Directory -Force -Path $cache | Out-Null
    Set-Status "Looking up the latest release of $($game.repo)..."
    $release = Get-LatestRelease $game.repo
    $asset = Select-Asset $release.assets $game.asset $game.exclude
    if (-not $asset) {
        throw "The latest release of $($game.repo) has no file matching '$($game.asset)'. Open the project page and see what it ships."
    }
    $file = Join-Path $cache $asset.name
    if (-not (Test-Path -LiteralPath $file) -or (Get-Item -LiteralPath $file).Length -ne $asset.size) {
        Set-Status "Downloading $($asset.name) ($(Format-Size $asset.size))..."
        Save-Url $asset.browser_download_url $file $asset.size
    }
    $dir = Get-GameDir $game
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    if ($game.kind -eq 'zip') {
        Set-Status "Unpacking $($asset.name)..."
        Expand-Archive -LiteralPath $file -DestinationPath $dir -Force
        if (-not (Find-GameExe $game $dir)) {
            throw "Unpacked $($asset.name), but nothing matching '$($game.exe)' is inside it."
        }
        Set-Status "$($game.title) is ready -- press Play. It asks for your disc image the first time."
    } else {
        Set-Status "Running $($asset.name) -- finish its own setup for $($game.title)."
        Start-Process -FilePath $file -Wait
        Set-Status "$($game.title) installed. If Play can't find it, start it from the Start menu."
    }
    Set-InstalledRelease $game $release.tag_name
    if ($updates.ContainsKey($game.id)) { $updates.Remove($game.id) }
}

function Start-Game($game) {
    if (-not $game -or $game.kind -eq 'soon') { return }
    foreach ($s in @($script:sessions)) {
        if (-not $s.Process.HasExited -and $s.Game.id -eq $game.id) {
            Set-Status "$($game.title) is already running."
            return
        }
    }
    if ($game.kind -eq 'page') {
        Start-Process "https://github.com/$($game.repo)"
        return
    }
    $exe = $null
    if ($game.kind -eq 'zip') {
        $exe = Find-GameExe $game (Get-GameDir $game)
    } else {
        # An installer of its own (Nebula Setup, Sonic Colours Setup) puts the program where
        # it likes; look in the places Windows installers of that kind use before giving up.
        foreach ($pattern in @($game.exe)) {
            $found = Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'Programs'), (Join-Path $env:LOCALAPPDATA $game.id) `
                -Filter $pattern -File -Recurse -Depth 4 -ErrorAction SilentlyContinue |
                Sort-Object Length -Descending | Select-Object -First 1
            if ($found) { $exe = $found.FullName; break }
        }
    }
    if ($exe) {
        $proc = Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe) -PassThru
        [void]$script:sessions.Add(@{ Process = $proc; Game = $game; Started = (Get-Date) })
        Set-Status "Playing $($game.title)... playtime is counting."
        return
    }
    $dir = Get-GameDir $game
    if (Test-Path -LiteralPath $dir) { Start-Process explorer.exe $dir }
    Set-Status "$($game.title) is not installed yet -- press Install first."
}

function Check-Updates {
    $checked = 0
    $found = 0
    foreach ($game in $games) {
        if ($game.kind -eq 'page' -or $game.kind -eq 'soon' -or -not (Test-GameReady $game)) { continue }
        Set-Status "Checking $($game.title)..."
        try {
            $release = Get-LatestRelease $game.repo
            $checked++
            if (Test-UpdateAvailable $game $release.tag_name) {
                $updates[$game.id] = $release.tag_name
                $found++
            } elseif ($updates.ContainsKey($game.id)) {
                $updates.Remove($game.id)
            }
        } catch {
            Set-Status "Could not check $($game.title): $($_.Exception.Message)"
            return
        }
    }
    if ($checked -eq 0) { Set-Status 'Nothing installed yet -- Install a game first.'; return }
    if ($found -eq 0) { Set-Status "All $checked installed game(s) are up to date." }
    else { Set-Status "$found of $checked installed game(s) have an update -- Install again to take it." }
}

# Every second while a game runs: the clock, and the moment it closes, the session's XP,
# the profile autosave and a copy of its saves. Several games can run at once; each one
# gets its own session booked when its own window closes.
$ticker = New-Object System.Windows.Forms.Timer
$ticker.Interval = 1000
$ticker.Add_Tick({
    if ($script:sessions.Count -eq 0) { return }
    $lines = @()
    $newMedals = @()
    foreach ($session in @($script:sessions)) {
        if (-not $session.Process.HasExited) { continue }
        [void]$script:sessions.Remove($session)
        $seconds = [int]((Get-Date) - $session.Started).TotalSeconds
        $game = $session.Game
        $gain = Add-PlaySession $profile $game.id $seconds
        $backup = Backup-GameSaves $game
        $newMedals += @(Sync-Profile)
        $line = "$($game.title) closed after $([int]($seconds / 60)) min -- +$gain XP."
        if ($backup) { $line += ' Saves backed up.' }
        $lines += $line
    }
    if ($lines.Count -gt 0) {
        Set-Status ($lines -join '   ')
        Announce-Medals $newMedals
        return
    }
    $live = $script:sessions[0]
    $mins = [int]((Get-Date) - $live.Started).TotalMinutes
    Set-Status "Playing $($live.Game.title) -- $mins min. XP and saves land when it closes."
})
$ticker.Start()

$list.Add_SelectedIndexChanged({ Show-Game (Selected-Game) })
$list.Add_ColumnClick({
    param($sender, $e)
    if ($script:sortColumn -eq $e.Column) {
        $script:sortAscending = -not $script:sortAscending
    } else {
        $script:sortColumn = $e.Column
        $script:sortAscending = $true
    }
    $labels = @('Game', 'Year', 'Ready')
    for ($i = 0; $i -lt $labels.Count; $i++) {
        $list.Columns[$i].Text = $labels[$i]
        if ($i -eq $script:sortColumn) {
            if ($script:sortAscending) { $list.Columns[$i].Text = $labels[$i] + ' ^' }
            else { $list.Columns[$i].Text = $labels[$i] + ' v' }
        }
    }
    Restore-Selection
})
$list.Add_DoubleClick({
    $game = Selected-Game
    if ($game -and (($game.kind -eq 'page') -or ($game.kind -ne 'soon' -and (Test-GameReady $game)))) { Start-Game $game }
})
$filter.Add_TextChanged({ Restore-Selection })
$allBox.Add_CheckedChanged({ Restore-Selection })
$installedBox.Add_CheckedChanged({ Restore-Selection })

$installButton.Add_Click({
    $game = Selected-Game
    if (-not $game -or $game.kind -eq 'soon') { return }
    $installButton.Enabled = $false
    try {
        Install-Game $game
    } catch {
        [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Wii Native') | Out-Null
        Set-Status 'Install did not finish -- see the message.'
    } finally {
        $installButton.Enabled = $true
        $new = @(Sync-Profile)
        Restore-Selection
        Announce-Medals $new
    }
})

$playButton.Add_Click({ Start-Game (Selected-Game) })

$folderButton.Add_Click({
    $game = Selected-Game
    if (-not $game -or $game.kind -eq 'soon') { return }
    $dir = Get-GameDir $game
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Start-Process explorer.exe $dir
})

$pageButton.Add_Click({
    $game = Selected-Game
    if ($game -and $game.repo) { Start-Process "https://github.com/$($game.repo)" }
})

$checkButton.Add_Click({
    $checkButton.Enabled = $false
    try { Check-Updates } finally { $checkButton.Enabled = $true; Restore-Selection }
})

$removeButton.Add_Click({
    $game = Selected-Game
    if (-not $game -or $game.kind -eq 'soon') { return }
    $answer = [System.Windows.Forms.MessageBox]::Show($form,
        "Remove $($game.title) and everything installed for it?", 'Wii Native', 'YesNo')
    if ($answer -ne 'Yes') { return }
    $dir = Get-GameDir $game
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    if ($updates.ContainsKey($game.id)) { $updates.Remove($game.id) }
    $null = Sync-Profile
    Restore-Selection
    Set-Status "Removed $($game.title)."
})

$profileButton.Add_Click({
    $new = @(Sync-Profile)
    Show-ProfileDialog $form $profile $games
    Announce-Medals $new
})

$backupButton.Add_Click({
    $game = Selected-Game
    if (-not $game -or $game.kind -eq 'soon') { return }
    Show-BackupsDialog $form $game
})

$form.Add_Shown({
    Update-ProfileLabel
    $null = Sync-Profile
    if ($settings.wholeLibrary -and -not $allBox.Checked) { $allBox.Checked = $true }
    Restore-Selection
    $list.Focus()
})

$form.Add_FormClosing({
    if ($SelfTest) { return }
    $settings.wholeLibrary = $allBox.Checked
    $settings.width = $form.Width
    $settings.height = $form.Height
    $game = Selected-Game
    if ($game) { $settings.lastGame = $game.id }
    try { Save-Settings $settings } catch { }
})

if ($SelfTest) {
    # CI's proof that the window really starts: build it, pump the message loop once, read
    # back what filled the list, close. Any startup failure exits non-zero with the message.
    $form.Show()
    [System.Windows.Forms.Application]::DoEvents()
    $rows = $list.Items.Count
    Write-Host ("selftest: {0} rows in the list, title '{1}', profile level {2}, library data {3} titles" -f `
        $rows, $title.Text, (Get-LevelInfo ([int]$profile.xp)).Level, $titles.Count)
    if ($rows -lt 1) { Write-Host 'selftest FAILED: the list is empty'; exit 1 }
    if ($libraryCount -le $games.Count) { Write-Host 'selftest FAILED: the library count did not beat the catalog'; exit 1 }
    $allBox.Checked = $true
    [System.Windows.Forms.Application]::DoEvents()
    Write-Host ("selftest: whole library on -> {0} rows" -f $list.Items.Count)
    if ($titles.Count -gt 0 -and $list.Items.Count -le $rows) { Write-Host 'selftest FAILED: whole library added nothing'; exit 1 }
    $script:sortColumn = 0
    $script:sortAscending = $true
    Restore-Selection
    $first = ([string]$list.Items[0].Text).ToLower()
    $last = ([string]$list.Items[$list.Items.Count - 1].Text).ToLower()
    Write-Host ("selftest: sorted by title, first '{0}', last '{1}'" -f $first, $last)
    if ($first -gt $last) { Write-Host 'selftest FAILED: sorting did not sort'; exit 1 }
    $script:sortColumn = -1
    Restore-Selection
    $allRows = $list.Items.Count
    $installedBox.Checked = $true
    [System.Windows.Forms.Application]::DoEvents()
    Write-Host ("selftest: installed only -> {0} of {1} rows" -f $list.Items.Count, $allRows)
    if ($list.Items.Count -ge $allRows) { Write-Host 'selftest FAILED: installed only kept every row'; exit 1 }
    $installedBox.Checked = $false
    [System.Windows.Forms.Application]::DoEvents()
    $form.Close()
    Write-Host 'selftest OK'
    exit 0
}

[void]$form.ShowDialog()
