# The dialogs WiiNative.ps1 opens beside its window: the profile page (level, XP, medals,
# per-game playtime) and one game's save backups. Dot-sourced after core.ps1 and the
# palette, so they read the same colours and the same core functions.

function Show-ProfileDialog($Owner, $Profile, $Games) {
    $info = Get-LevelInfo ([int]$Profile.xp)
    $dialog = New-Object System.Windows.Forms.Form
    $dialog.Text = 'Wii Native -- Profile'
    $dialog.Size = New-Object System.Drawing.Size -ArgumentList 760, 560
    $dialog.StartPosition = 'CenterParent'
    $dialog.BackColor = $bg
    $dialog.ForeColor = $text
    $dialog.Font = New-Object System.Drawing.Font -ArgumentList 'Segoe UI', 10
    $dialog.MinimizeBox = $false

    $head = New-Object System.Windows.Forms.Label
    $head.Text = "Level $($info.Level)  -  $([int]$Profile.xp) XP  -  $($info.Into)/$($info.Needed) into the next level"
    $head.Font = New-Object System.Drawing.Font -ArgumentList 'Segoe UI', 13, ([System.Drawing.FontStyle]::Bold)
    $head.ForeColor = $text
    $head.AutoSize = $true
    $head.Location = New-Object System.Drawing.Point -ArgumentList 16, 14

    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Location = New-Object System.Drawing.Point -ArgumentList 16, 48
    $bar.Size = New-Object System.Drawing.Size -ArgumentList 700, 14
    $bar.Minimum = 0
    $bar.Maximum = [Math]::Max(1, [int]$info.Needed)
    $bar.Value = [Math]::Min([int]$info.Into, [int]$info.Needed)

    $total = Get-TotalMinutes $Profile
    $sum = New-Object System.Windows.Forms.Label
    $sum.Text = ("{0} minutes played across {1} game(s) -- {2} of {3} medals" -f [int]$total, $Profile.games.Count, @($Profile.medals).Count, $script:MEDALS.Count)
    $sum.ForeColor = $dim
    $sum.AutoSize = $true
    $sum.Location = New-Object System.Drawing.Point -ArgumentList 16, 70

    $medals = New-Object System.Windows.Forms.ListView
    $medals.View = 'Details'
    $medals.FullRowSelect = $true
    $medals.MultiSelect = $false
    $medals.Location = New-Object System.Drawing.Point -ArgumentList 16, 100
    $medals.Size = New-Object System.Drawing.Size -ArgumentList 700, 180
    $medals.BackColor = $panelBg
    $medals.ForeColor = $text
    $medals.BorderStyle = 'FixedSingle'
    [void]$medals.Columns.Add('Medal', 180)
    [void]$medals.Columns.Add('How it is earned', 480)
    foreach ($m in $script:MEDALS) {
        $got = $Profile.medals -contains $m.id
        $rowText = if ($got) { "$($m.name)" } else { "(locked) $($m.name)" }
        $row = New-Object System.Windows.Forms.ListViewItem -ArgumentList $rowText
        [void]$row.SubItems.Add($m.hint)
        if ($got) { $row.ForeColor = $accent } else { $row.ForeColor = $dim }
        [void]$medals.Items.Add($row)
    }

    $played = New-Object System.Windows.Forms.ListView
    $played.View = 'Details'
    $played.FullRowSelect = $true
    $played.MultiSelect = $false
    $played.Location = New-Object System.Drawing.Point -ArgumentList 16, 290
    $played.Size = New-Object System.Drawing.Size -ArgumentList 700, 190
    $played.BackColor = $panelBg
    $played.ForeColor = $text
    $played.BorderStyle = 'FixedSingle'
    [void]$played.Columns.Add('Game', 320)
    [void]$played.Columns.Add('Minutes', 70)
    [void]$played.Columns.Add('Sessions', 70)
    [void]$played.Columns.Add('Last played', 140)
    $names = @{}
    foreach ($g in @($Games)) { $names[$g.id] = $g.title }
    foreach ($id in $Profile.games.Keys) {
        $entry = $Profile.games[$id]
        $label = if ($names.ContainsKey($id)) { $names[$id] } else { $id }
        $row = New-Object System.Windows.Forms.ListViewItem -ArgumentList $label
        [void]$row.SubItems.Add([string][int][double]$entry.minutes)
        [void]$row.SubItems.Add([string][int]$entry.sessions)
        [void]$row.SubItems.Add([string]$entry.last)
        [void]$played.Items.Add($row)
    }

    $close = New-Object System.Windows.Forms.Button
    $close.Text = 'Close'
    $close.AutoSize = $true
    $close.MinimumSize = New-Object System.Drawing.Size -ArgumentList 100, 32
    $close.FlatStyle = 'Flat'
    $close.BackColor = $accent
    $close.ForeColor = [System.Drawing.Color]::White
    $close.Location = New-Object System.Drawing.Point -ArgumentList 614, 486
    $close.Add_Click({ $dialog.Close() })

    $dialog.Controls.AddRange(@($head, $bar, $sum, $medals, $played, $close))
    $dialog.CancelButton = $close
    [void]$dialog.ShowDialog($Owner)
    $dialog.Dispose()
}

function Show-BackupsDialog($Owner, $Game) {
    # One game's save backups: list them, restore one (the current saves are kept first).
    $dialog = New-Object System.Windows.Forms.Form
    $dialog.Text = "Wii Native -- $($Game.title) backups"
    $dialog.Size = New-Object System.Drawing.Size -ArgumentList 560, 400
    $dialog.StartPosition = 'CenterParent'
    $dialog.BackColor = $bg
    $dialog.ForeColor = $text
    $dialog.Font = New-Object System.Drawing.Font -ArgumentList 'Segoe UI', 10
    $dialog.MinimizeBox = $false

    $hint = New-Object System.Windows.Forms.Label
    $hint.Text = 'A copy of the saves is kept after every session. Pick one and restore.'
    $hint.ForeColor = $dim
    $hint.AutoSize = $true
    $hint.Location = New-Object System.Drawing.Point -ArgumentList 16, 14

    $listBox = New-Object System.Windows.Forms.ListBox
    $listBox.Location = New-Object System.Drawing.Point -ArgumentList 16, 44
    $listBox.Size = New-Object System.Drawing.Size -ArgumentList 510, 240
    $listBox.BackColor = $panelBg
    $listBox.ForeColor = $text
    $listBox.BorderStyle = 'FixedSingle'
    foreach ($b in @(Get-GameBackups $Game)) { [void]$listBox.Items.Add($b.Name) }
    if ($listBox.Items.Count -gt 0) { $listBox.SelectedIndex = 0 }

    $restore = New-Object System.Windows.Forms.Button
    $restore.Text = 'Restore this backup'
    $restore.AutoSize = $true
    $restore.MinimumSize = New-Object System.Drawing.Size -ArgumentList 150, 32
    $restore.FlatStyle = 'Flat'
    $restore.BackColor = $accent
    $restore.ForeColor = [System.Drawing.Color]::White
    $restore.Location = New-Object System.Drawing.Point -ArgumentList 16, 300

    $close = New-Object System.Windows.Forms.Button
    $close.Text = 'Close'
    $close.AutoSize = $true
    $close.MinimumSize = New-Object System.Drawing.Size -ArgumentList 100, 32
    $close.FlatStyle = 'Flat'
    $close.BackColor = $panelBg
    $close.ForeColor = $text
    $close.Location = New-Object System.Drawing.Point -ArgumentList 426, 300
    $close.Add_Click({ $dialog.Close() })

    $restore.Add_Click({
        if ($listBox.SelectedIndex -lt 0) { return }
        $stamp = [string]$listBox.SelectedItem
        $root = Join-Path (Join-Path (Get-WiiNativeRoot) 'backups') $Game.id
        try {
            $null = Restore-GameBackup $Game (Join-Path $root $stamp)
            [System.Windows.Forms.MessageBox]::Show($dialog,
                "Restored the saves from $stamp.`r`nThe saves you had are kept as a new backup.", 'Wii Native') | Out-Null
            $dialog.Close()
        } catch {
            [System.Windows.Forms.MessageBox]::Show($dialog, $_.Exception.Message, 'Wii Native') | Out-Null
        }
    })

    $dialog.Controls.AddRange(@($hint, $listBox, $restore, $close))
    $dialog.CancelButton = $close
    [void]$dialog.ShowDialog($Owner)
    $dialog.Dispose()
}
