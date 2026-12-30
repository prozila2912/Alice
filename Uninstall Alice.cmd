@echo off
title Uninstall Alice
set "ALICE_SELF=%~f0"
set "ALICE_ARG=%~1"
cd /d "%TEMP%"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:ALICE_SELF); & ([scriptblock]::Create($t.Substring($t.LastIndexOf('#PS'+'START#'))))" & exit
#PSSTART#
# Removes Alice from this PC. /quiet skips the question (for tests).
$quiet = $env:ALICE_ARG -eq '/quiet'
Add-Type -AssemblyName System.Windows.Forms
$folder = Split-Path $env:ALICE_SELF -Parent; $problems = New-Object System.Collections.ArrayList
if (-not (Test-Path -LiteralPath "$folder\Program\Alice.ps1") -or -not (Test-Path -LiteralPath "$folder\Keys - private")) {
    [void][System.Windows.Forms.MessageBox]::Show('Alice is not installed in the folder this file is in. Use Uninstall Alice in the Start menu.', 'Uninstall Alice'); return
}
if (-not $quiet) {
    $text = "This removes Alice, her settings, saved chats and saved keys from:`n$folder`n`nIt cannot be undone. The app on your phone stays until you uninstall it there. Your keys also stay valid on the Claude and ElevenLabs websites until you delete them there.`n`nRemove Alice now?"
    if ([System.Windows.Forms.MessageBox]::Show($text, 'Uninstall Alice', 'OKCancel', 'Warning') -ne 'OK') { return }
}
function Invoke-Step([string]$name, [scriptblock]$action) { Write-Host $name; try { & $action } catch { [void]$problems.Add("$name - $($_.Exception.Message)") } }

# Only Alice's own programs, found by the folder they run from.
Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='node.exe'" | Where-Object {
    ($_.Name -eq 'powershell.exe' -and $_.CommandLine -and ($_.CommandLine.Contains("$folder\Program\Alice") -or $_.CommandLine.Contains("$folder\Program\Ask-Claude.ps1"))) -or ($_.Name -eq 'node.exe' -and $_.ExecutablePath -eq "$folder\Phone app\node.exe")
} | ForEach-Object { $id = $_.ProcessId; Invoke-Step "Closing Alice ($id)" { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 500 } }

# Shortcuts, but only those that point at this Alice.
$shell = New-Object -ComObject WScript.Shell
foreach ($place in 'Desktop', 'Startup', 'Programs') { foreach ($name in 'Alice.lnk', 'Alice Dashboard.lnk', 'Uninstall Alice.lnk') {
    $link = Join-Path ([Environment]::GetFolderPath($place)) $name
    if (Test-Path -LiteralPath $link) { $s = $shell.CreateShortcut($link); if ("$($s.TargetPath) $($s.Arguments)".Contains("$folder\")) { Invoke-Step "Removing $name" { Remove-Item -LiteralPath $link -Force -ErrorAction Stop } } }
} }
$rule = { @(Get-NetFirewallApplicationFilter -Program "$folder\Phone app\node.exe" -ErrorAction SilentlyContinue).Count }
if (& $rule) {
    Invoke-Step 'Removing the Wi-Fi permission of the phone app (Windows asks you to allow this)' {
        $node = "$folder\Phone app\node.exe".Replace("'", "''"); $work = "Get-NetFirewallApplicationFilter -Program '$node' | Get-NetFirewallRule | Remove-NetFirewallRule"
        Start-Process powershell.exe "-NoProfile -WindowStyle Hidden -EncodedCommand $([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($work)))" -Verb RunAs -WindowStyle Hidden -Wait
        if (& $rule) { throw 'it is still there' }
    }
}
Invoke-Step 'Removing the files' {
    foreach ($d in 'Program', 'Phone app', 'Pictures', 'Buttons', 'Keys - private', 'Settings and chats', 'Working files - leave alone') { if (Test-Path -LiteralPath "$folder\$d") { Remove-Item -LiteralPath "$folder\$d" -Recurse -Force -ErrorAction Stop } }
    foreach ($f in 'READ ME.txt', 'LICENSE.txt', 'THIRD-PARTY.txt', 'Uninstall Alice.cmd') { if (Test-Path -LiteralPath "$folder\$f") { Remove-Item -LiteralPath "$folder\$f" -Force -ErrorAction Stop } }
    if (-not (Get-ChildItem -LiteralPath $folder -Force)) { Remove-Item -LiteralPath $folder -ErrorAction Stop }   # stays if you put something of your own in it
}
if ($quiet) { "problems: $($problems -join '; ')"; return }
if ($problems.Count) { [void][System.Windows.Forms.MessageBox]::Show("Some parts could not be removed:`n`n$($problems -join "`n")", 'Uninstall Alice', 'OK', 'Warning') }
else { [void][System.Windows.Forms.MessageBox]::Show('Alice has been removed.', 'Uninstall Alice', 'OK', 'Information') }
