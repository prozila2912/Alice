# Installs Alice for the person who is signed in to Windows. No administrator rights, nothing downloaded.
# -Quiet installs without a window; -Dest and -NoLinks are for tests; -Picture saves a picture of the window instead of showing it.
param([string]$Dest = (Join-Path $env:USERPROFILE 'Alice'), [switch]$Quiet, [switch]$NoLinks, [string]$Picture)
$ErrorActionPreference = 'Stop'
$from = Split-Path $PSScriptRoot -Parent
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$programs = [Environment]::GetFolderPath('Programs'); $desktop = [Environment]::GetFolderPath('Desktop'); $startup = [Environment]::GetFolderPath('Startup')

function Test-Speech { try { Add-Type -AssemblyName System.Speech; return [bool]@([System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers() | Where-Object { $_.Culture.Name -like 'en*' }).Count } catch { return $false } }
function Get-Running { @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -and $_.CommandLine.Contains("$Dest\Program\Alice") }) }

# Leaves files alone that are already the same, and waits a moment for one that is still being closed.
function Copy-New([string]$file, [string]$to) {
    if ((Test-Path -LiteralPath $to) -and (Get-FileHash -LiteralPath $file).Hash -eq (Get-FileHash -LiteralPath $to).Hash) { return }
    for ($i = 0; ; $i++) { try { Copy-Item -LiteralPath $file -Destination $to -Force -ErrorAction Stop; return } catch { if ($i -ge 12) { throw }; Start-Sleep -Milliseconds 500 } }
}
function Install-Files([bool]$OnDesktop, [bool]$WithWindows) {
    # Something else that happens to be called Alice is left alone.
    if ((Test-Path -LiteralPath $Dest) -and (Get-ChildItem -LiteralPath $Dest -Force) -and -not (Test-Path -LiteralPath "$Dest\Program\Alice.ps1")) { throw "There is already a folder called $Dest with other things in it. Rename that folder, then try again." }
    # An older Alice is asked to close first. Settings, chats and keys stay.
    if (@(Get-Running).Count) {
        if (Test-Path -LiteralPath "$Dest\Working files - leave alone\signals") { [IO.File]::WriteAllText("$Dest\Working files - leave alone\signals\quit", '') }
        for ($i = 0; $i -lt 16 -and @(Get-Running | Where-Object { $_.CommandLine.Contains('\Alice.ps1') }).Count; $i++) { Start-Sleep -Milliseconds 500 }
        Get-Running | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep 1
    }
    # The program of the phone link closes with Alice. If it is still there, it is stopped, but only the one in this folder.
    Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$Dest\Phone app\node.exe" } | Stop-Process -Force -ErrorAction SilentlyContinue
    foreach ($d in 'Program', 'Settings and chats', 'Keys - private', 'Working files - leave alone\signals', 'Pictures', 'Buttons', 'Phone app') { [void][IO.Directory]::CreateDirectory("$Dest\$d") }
    foreach ($d in 'Program', 'Pictures', 'Phone app') { Get-ChildItem -LiteralPath "$from\$d" -File | ForEach-Object { Copy-New $_.FullName "$Dest\$d\$($_.Name)" } }
    if (Test-Path -LiteralPath "$Dest\Program\Ask-Claude.ps1") { Remove-Item -LiteralPath "$Dest\Program\Ask-Claude.ps1" -Force }   # its older name
    foreach ($f in 'Uninstall Alice.cmd', 'READ ME.txt', 'LICENSE.txt', 'THIRD-PARTY.txt') { if (Test-Path -LiteralPath "$from\$f") { Copy-Item -LiteralPath "$from\$f" -Destination $Dest -Force } }
    Get-ChildItem -LiteralPath $Dest -Recurse -File | Unblock-File   # you chose to install these, so Windows need not ask about each one

    $shell = New-Object -ComObject WScript.Shell
    function Save-Link([string]$path, [string]$script) {
        $s = $shell.CreateShortcut($path); $s.TargetPath = $ps; $s.Arguments = "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Dest\Program\$script`""
        $s.IconLocation = "$Dest\Pictures\Alice.ico,0"; $s.WorkingDirectory = "$Dest\Program"; $s.WindowStyle = 7; $s.Save()
    }
    foreach ($b in 'Talk', 'Stop', 'Mic', 'Quit') {
        $s = $shell.CreateShortcut("$Dest\Buttons\$b.lnk"); $s.TargetPath = "$env:SystemRoot\System32\cmd.exe"; $s.Arguments = "/c type nul > `"$Dest\Working files - leave alone\signals\$($b.ToLower())`""
        $s.IconLocation = "$Dest\Pictures\Alice.ico,0"; $s.WindowStyle = 7; $s.Save()
    }
    if (-not $NoLinks) {
        Save-Link "$programs\Alice.lnk" 'Alice.ps1'; Save-Link "$programs\Alice Dashboard.lnk" 'AliceDashboard.ps1'
        $s = $shell.CreateShortcut("$programs\Uninstall Alice.lnk"); $s.TargetPath = "$Dest\Uninstall Alice.cmd"; $s.IconLocation = "$Dest\Pictures\Alice.ico,0"; $s.Save()
        if ($OnDesktop) { Save-Link "$desktop\Alice.lnk" 'Alice.ps1' }
        if ($WithWindows) { Save-Link "$startup\Alice.lnk" 'Alice.ps1' } elseif (Test-Path -LiteralPath "$startup\Alice.lnk") { Remove-Item -LiteralPath "$startup\Alice.lnk" -Force }
    }
}
if ($Quiet) { Install-Files $true $false; 'installed'; return }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Install Alice" Width="620" SizeToContent="Height" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen" Background="#150506" Foreground="White" FontFamily="Segoe UI" FontSize="14">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Foreground" Value="White"/><Setter Property="Padding" Value="18,9"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="#401014" BorderBrush="#A33" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#6A1A20"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#FFC4BE"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="RadioButton"><Setter Property="Foreground" Value="White"/><Setter Property="Margin" Value="0,0,26,0"/></Style>
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="White"/><Setter Property="Margin" Value="0,0,0,8"/></Style>
    <Style x:Key="Box" TargetType="Border"><Setter Property="Background" Value="#260A0D"/><Setter Property="BorderBrush" Value="#5A1A1F"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="12"/><Setter Property="Padding" Value="18,14"/><Setter Property="Margin" Value="0,0,0,12"/></Style>
    <Style x:Key="Note" TargetType="TextBlock"><Setter Property="Foreground" Value="#E3B9B5"/><Setter Property="FontSize" Value="13"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
  </Window.Resources>
  <StackPanel Margin="26,22">
    <StackPanel Orientation="Horizontal" Margin="0,0,0,18"><Image x:Name="Logo" Width="64" Height="64"/><StackPanel Margin="18,0,0,0" VerticalAlignment="Center"><TextBlock Text="Alice" FontSize="30" FontWeight="Light"/><TextBlock Style="{StaticResource Note}" Text="Your own voice assistant for Windows"/></StackPanel></StackPanel>
    <StackPanel x:Name="First">
      <Border Style="{StaticResource Box}"><StackPanel>
        <TextBlock Text="1. Who she thinks with" FontWeight="SemiBold" FontSize="16"/>
        <WrapPanel Margin="0,10,0,4"><RadioButton x:Name="claude" GroupName="Brain" Content="Claude" IsChecked="True"/><RadioButton x:Name="gemini" GroupName="Brain" Content="Gemini"/><RadioButton x:Name="gpt" GroupName="Brain" Content="GPT"/></WrapPanel>
        <TextBlock Style="{StaticResource Note}" Margin="0,4,0,10" Text="Pick one, make an API key on its website and paste it here. You pay that company for what you use, so set a spending limit there too. The key is stored encrypted on this PC and only sent to them."/>
        <TextBlock x:Name="More" Style="{StaticResource Note}" Margin="0,0,0,10" Visibility="Collapsed" Text="Google's terms ask you to be 18 or older, and it may use what you ask on the free plan. Alice can't look things up online with Gemini."/>
        <DockPanel><Button x:Name="Get" DockPanel.Dock="Right" Content="Get a key" Margin="10,0,0,0"/><PasswordBox x:Name="Key" AutomationProperties.Name="API key" Background="#150506" Foreground="White" BorderBrush="#A33" Padding="8" CaretBrush="White" VerticalContentAlignment="Center"/></DockPanel>
        <TextBlock Style="{StaticResource Note}" Margin="0,8,0,0" Text="You can leave this empty and add it later in Alice's settings."/>
      </StackPanel></Border>
      <Border Style="{StaticResource Box}"><StackPanel>
        <TextBlock Text="2. What you want" FontWeight="SemiBold" FontSize="16" Margin="0,0,0,10"/>
        <CheckBox x:Name="Desk" Content="Put Alice on the Desktop" IsChecked="True"/>
        <CheckBox x:Name="Boot" Content="Start Alice together with Windows" IsChecked="False"/>
      </StackPanel></Border>
      <Border Style="{StaticResource Box}"><TextBlock Style="{StaticResource Note}" Text="Good to know: while Alice runs, your microphone waits for &quot;Hey Alice&quot;. When you ask, she can open and close apps, open websites, control music and type a message for you, but she never presses send. Your question and the names of your apps go to the AI you pick. You can remove everything with Uninstall Alice in the Start menu."/></Border>
    </StackPanel>
    <TextBlock x:Name="State" TextWrapping="Wrap" Margin="2,0,0,14" Visibility="Collapsed"/>
    <DockPanel LastChildFill="False"><Button x:Name="Go" DockPanel.Dock="Right" Content="Install" IsDefault="True"/><Button x:Name="No" DockPanel.Dock="Right" Content="Cancel" IsCancel="True" Margin="0,0,10,0"/></DockPanel>
  </StackPanel>
</Window>
'@
$win = [System.Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml)); $ui = @{}
foreach ($n in 'claude', 'gemini', 'gpt', 'More', 'Logo', 'First', 'Key', 'Get', 'Desk', 'Boot', 'State', 'Go', 'No') { $ui[$n] = $win.FindName($n) }
$pic = New-Object System.Windows.Media.Imaging.BitmapImage; $pic.BeginInit(); $pic.CacheOption = 'OnLoad'; $pic.UriSource = [uri]"$from\Pictures\alice.png"; $pic.EndInit(); $ui.Logo.Source = $pic
$show = @{ done = $false }
function Show-State([string]$text) { $ui.State.Text = $text; $ui.State.Visibility = 'Visible'; $win.Dispatcher.Invoke([action] { }, 'Background') }
if (-not (Test-Speech)) { Show-State 'Windows has no English speech recognition on this PC yet, and Alice needs it to hear you. In Windows, open Settings > Time and language > Language and region, add English (with Speech), then install Alice.'; $ui.Go.IsEnabled = $false }
$sites = @{ claude = 'https://platform.claude.com/settings/keys'; gemini = 'https://aistudio.google.com/apikey'; gpt = 'https://platform.openai.com/settings/organization/api-keys' }
function Get-Pick { foreach ($b in 'gemini', 'gpt') { if ($ui[$b].IsChecked) { return $b } }; return 'claude' }
# Installing again starts with the one that was chosen before.
try { $old = [IO.File]::ReadAllText("$Dest\Settings and chats\brain.txt").Trim(); if ($sites.ContainsKey($old)) { $ui[$old].IsChecked = $true } } catch { }
foreach ($b in 'claude', 'gemini', 'gpt') { $ui[$b].add_Checked({ $ui.Key.Clear(); $ui.More.Visibility = if ((Get-Pick) -eq 'gemini') { 'Visible' } else { 'Collapsed' } }) }
if ((Get-Pick) -eq 'gemini') { $ui.More.Visibility = 'Visible' }
$ui.Get.add_Click({ Start-Process $sites[(Get-Pick)] })
$ui.Go.add_Click({
    if ($show.done) { Start-Process "$programs\Alice.lnk"; $win.Close(); return }
    $ui.Go.IsEnabled = $ui.No.IsEnabled = $false; $extra = ''
    try {
        Show-State 'Installing...'
        Install-Files ([bool]$ui.Desk.IsChecked) ([bool]$ui.Boot.IsChecked)
        $key = $ui.Key.Password.Trim(); $ui.Key.Clear(); $pick = Get-Pick; $keyFile = "$Dest\Keys - private\$pick.key"
        [IO.File]::WriteAllText("$Dest\Settings and chats\brain.txt", $pick)
        if ($key) {
            Show-State 'Checking your key...'
            [IO.File]::WriteAllText($keyFile, (ConvertFrom-SecureString (ConvertTo-SecureString $key -AsPlainText -Force))); $key = $null
            $info = New-Object System.Diagnostics.ProcessStartInfo $ps, "-NoProfile -ExecutionPolicy Bypass -File `"$Dest\Program\Ask-AI.ps1`" -Check"; $info.UseShellExecute = $false; $info.CreateNoWindow = $true; $info.RedirectStandardError = $true; $info.StandardErrorEncoding = [Text.Encoding]::UTF8
            $p = [System.Diagnostics.Process]::Start($info); $why = $p.StandardError.ReadToEnd().Trim(); $p.WaitForExit()
            $extra = if ($p.ExitCode -eq 0) { ' Your key works.' } else { " But there is a problem with the key: $why" }
        } elseif (-not (Test-Path -LiteralPath $keyFile)) { $extra = ' Add your key in her dashboard under Settings, API keys before you ask her something.' }
        $show.done = $true; $ui.First.Visibility = 'Collapsed'; $ui.No.Visibility = 'Collapsed'; $ui.Go.Content = 'Start Alice'; $ui.Go.IsEnabled = $true
        Show-State "Alice is installed.$extra`n`nStart her, then say `"Hey Alice`" and ask something. Her dashboard and settings are in the Start menu under Alice Dashboard."
    } catch { Show-State "That didn't work: $($_.Exception.Message)"; $ui.Go.IsEnabled = $ui.No.IsEnabled = $true }
})
if ($Picture) {
    $win.WindowStartupLocation = 'Manual'; $win.Left = -4000; $win.ShowActivated = $false; $win.ShowInTaskbar = $false; $win.Show(); $win.UpdateLayout(); $win.Dispatcher.Invoke([action] { }, 'ApplicationIdle')
    $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ([int]$win.ActualWidth), ([int]$win.ActualHeight), 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32); $bmp.Render($win)
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp)); $f = [IO.File]::Create($Picture); $enc.Save($f); $f.Close(); $win.Close(); return
}
[void]$win.ShowDialog()
