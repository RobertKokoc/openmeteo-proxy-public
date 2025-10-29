#########################################################################
#  A360 | OPENMETEO WATCH PANEL (Stable v1.1, PS7/.NET 8)
#  Autor: Robert K. | 2025
#########################################################################

# --- Kodowanie/WinForms ---
chcp 65001 > $null
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# --- Powiadomienia (PS7: BurntToast; fallback WinRT dla PS 5.1) ---
$BurntToastAvailable = $false
if (Get-Module -ListAvailable -Name BurntToast) {
    Import-Module BurntToast -ErrorAction SilentlyContinue
    $BurntToastAvailable = $true
}

function Show-Toast($title, $message) {
    try {
        if ($BurntToastAvailable) {
            New-BurntToastNotification -Text $title, $message | Out-Null
        } else {
            # WinRT fallback (PS 5.1) – tu nie wywołujemy w PS7
            # Pozostawiony tylko jako kompatybilny stub
            Write-Host "[i] Toast: $title - $message"
        }
    } catch { Write-Host "[warn] Toast error: $($_.Exception.Message)" }
}

# --- Ścieżki/parametry ---
$RepoPath       = "$PSScriptRoot"
$ScriptPath     = Join-Path $RepoPath "privatecommand.ps1"
$LogFile        = Join-Path $RepoPath "commit.log"
$IntervalMin    = 30

# --- Form + log area ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "A360 | MDDAi | OpenMeteo Watch Panel"
$form.StartPosition = "CenterScreen"
$form.Size = [Drawing.Size]::new(700, 500)
$form.KeyPreview = $true

$tb = New-Object System.Windows.Forms.TextBox
$tb.Multiline  = $true
$tb.ScrollBars = "Vertical"
$tb.Font       = New-Object System.Drawing.Font("Consolas",10)
$tb.Size       = [Drawing.Size]::new(640, 360)
$tb.Location   = [Drawing.Point]::new(20, 60)
$form.Controls.Add($tb)

$lbl = New-Object System.Windows.Forms.Label
$lbl.Text      = "Status: WERYFIKUJĘ"
$lbl.Font      = New-Object System.Drawing.Font("Consolas",12,[Drawing.FontStyle]::Bold)
$lbl.Size      = [Drawing.Size]::new(300, 28)
$lbl.Location  = [Drawing.Point]::new(60, 20)
$form.Controls.Add($lbl)

$st = New-Object System.Windows.Forms.Panel
$st.Size      = [Drawing.Size]::new(30,30)
$st.Location  = [Drawing.Point]::new(20,20)
$st.BackColor = [Drawing.Color]::Gray
$form.Controls.Add($st)

$btn = New-Object System.Windows.Forms.Button
$btn.Text      = "Stop (Ctrl+S)"
$btn.Size      = [Drawing.Size]::new(220,30)
$btn.Location  = [Drawing.Point]::new(440,420)
$form.Controls.Add($btn)

# --- Ikona okna ---
$MainIco = Join-Path $RepoPath "A360.ico"
if (Test-Path $MainIco) { $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon($MainIco) }

# --- Tray icon + menu ---
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Visible = $true
$notify.Text    = "A360 OpenMeteo Watch"
try {
    if (Test-Path $MainIco) {
        $fs = [IO.File]::OpenRead($MainIco)
        $ico = New-Object Drawing.Icon($fs)
        $notify.Icon = $ico
        $fs.Close()
    } else {
        $notify.Icon = [System.Drawing.SystemIcons]::Information
    }
} catch { $notify.Icon = [System.Drawing.SystemIcons]::Information }

$cms = New-Object System.Windows.Forms.ContextMenuStrip
$miShow = New-Object System.Windows.Forms.ToolStripMenuItem
$miShow.Text = "Show Panel"
$miShow.Add_Click({
    if ($form.WindowState -eq [System.Windows.Forms.FormWindowState]::Minimized) {
        $form.WindowState = [System.Windows.Forms.FormWindowState]::Normal
    }
    $form.Activate()
})
$miExit = New-Object System.Windows.Forms.ToolStripMenuItem
$miExit.Text = "Exit"
$miExit.Add_Click({
    $notify.Visible = $false
    $form.Close()
})
[void]$cms.Items.Add($miShow)
[void]$cms.Items.Add($miExit)
$notify.ContextMenuStrip = $cms

# --- Dynamiczny kolor ikony (zielony/żółty/czerwony) ---
$icoGreen  = Join-Path $RepoPath "A360-green.ico"
$icoYellow = Join-Path $RepoPath "A360-yellow.ico"
$icoRed    = Join-Path $RepoPath "A360-red.ico"

function Set-TrayStatus($state) {
    # $state: "OK" | "WARN" | "ERROR"
    try {
        switch ($state) {
            "OK"    {
                if (Test-Path $icoGreen)  { $notify.Icon = [Drawing.Icon]::new([IO.File]::OpenRead($icoGreen)) }
                else { $notify.Icon = [System.Drawing.SystemIcons]::Information }
                $st.BackColor = [Drawing.Color]::LightGreen
            }
            "WARN"  {
                if (Test-Path $icoYellow) { $notify.Icon = [Drawing.Icon]::new([IO.File]::OpenRead($icoYellow)) }
                else { $notify.Icon = [System.Drawing.SystemIcons]::Warning }
                $st.BackColor = [Drawing.Color]::Khaki
            }
            "ERROR" {
                if (Test-Path $icoRed)    { $notify.Icon = [Drawing.Icon]::new([IO.File]::OpenRead($icoRed)) }
                else { $notify.Icon = [System.Drawing.SystemIcons]::Error }
                $st.BackColor = [Drawing.Color]::IndianRed
            }
        }
    } catch { $notify.Icon = [System.Drawing.SystemIcons]::Information }
}

# --- Zdarzenia UI ---
$btn.Add_Click({ $form.Close() })
$form.Add_KeyDown({ if ($_.Control -and $_.KeyCode -eq 'S') { $form.Close() } })

# --- Timer ---
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000 * 60 * $IntervalMin

function LogLine($msg) { $tb.AppendText($msg + "`r`n") }

function Run-UpdateCycle {
    $now = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    LogLine "[${now}] Checking for updates..."
    try {
        $out = & $ScriptPath 2>&1
        # opcjonalnie: LogLine ($out | Out-String)
        $lbl.Text = "Status: ZWERYFIKOWANY-OK"
        Set-TrayStatus -state "OK"

        # tooltip + balloon
        $notify.Text = "A360 Watch – Last update: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | Status: ✅ OK"
        $notify.BalloonTipTitle = "A360 OpenMeteo"
        $notify.BalloonTipText  = "✅ Dane zostały zaktualizowane pomyślnie."
        $notify.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Info
        $notify.ShowBalloonTip(6000)

        # toast
        Show-Toast "✅ Dane zaktualizowane" "Plik warszawa.json został zaktualizowany pomyślnie."

        # log hash
        $hash = if (Test-Path (Join-Path $RepoPath "warszawa.json")) {
            (Get-FileHash (Join-Path $RepoPath "warszawa.json") -Algorithm SHA256).Hash.Substring(0,10)
        } else { "nohash" }
        Add-Content -Path $LogFile -Value "[$now] Status: OK | Hash: $hash"
    }
    catch {
        $lbl.Text = "Status: ERROR"
        Set-TrayStatus -state "ERROR"

        $notify.Text = "A360 Watch – Last update: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | Status: ❌ ERROR"
        $notify.BalloonTipTitle = "A360 OpenMeteo"
        $notify.BalloonTipText  = "⚠️ Błąd podczas aktualizacji danych Open-Meteo."
        $notify.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Error
        $notify.ShowBalloonTip(4000)

        Show-Toast "❌ Błąd aktualizacji" "Wystąpił problem z pobraniem/zapisem danych."
        Add-Content -Path $LogFile -Value "[$now] Status: ERROR | $($_.Exception.Message)"
    }
    LogLine "Next check in $IntervalMin minutes..."
    LogLine ""
}

# --- Startup: tekst i balloon-tip ---
LogLine "A360 Watch started..."
$notify.BalloonTipTitle = "A360 OpenMeteo"
$notify.BalloonTipText  = "Panel uruchomiony. Pierwsza aktualizacja za 3 s…"
$notify.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Info
$notify.ShowBalloonTip(6000)

# --- Uruchom pierwszy cykl po pokazaniu okna (raz), potem start timera ---
$form.Add_Shown({
    Start-Sleep -Seconds 3       # krótki rozbieg: tray/toast
    Run-UpdateCycle
    $timer.Start()
})

# --- Pętla zdarzeń WinForms (stabilna) ---
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::Run($form)

# --- Cleanup ---
try {
    if ($notify) { $notify.Visible = $false; $notify.Dispose() }
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
} catch {}

