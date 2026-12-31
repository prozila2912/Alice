# Alice's dashboard. Shows what the pop-up (Alice.ps1) is doing, reads its status.json, and sends it button presses.
param([string]$Picture, [switch]$Chats, [string]$Find, [switch]$Full, [int]$Left = -5000, [string]$Say, [string]$Settings)   # -Settings: open that page of the settings. -Say: send this in the first chat found and wait for the answer. testing only: save a picture of the window here, with the old chats open and searched or in full screen at this place, and close
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Runtime.WindowsRuntime, Microsoft.VisualBasic
$mutex = New-Object System.Threading.Mutex($false, 'AliceDashboard')

# Where things are. These labelled folders sit next to the Program folder this file is in.
$root = Split-Path $PSScriptRoot -Parent; $dataFolder = Join-Path $root 'Settings and chats'; $keyFolder = Join-Path $root 'Keys - private'
$workFolder = Join-Path $root 'Working files - leave alone'; $pictureFolder = Join-Path $root 'Pictures'
foreach ($folder in $dataFolder, $keyFolder, $workFolder, $pictureFolder) { [void][IO.Directory]::CreateDirectory($folder) }
$showFile = Join-Path $workFolder 'show-settings'   # tells a dashboard that is already open to show the settings
if (-not $Picture -and -not $mutex.WaitOne(0)) { if ($Settings) { [IO.File]::WriteAllText($showFile, $Settings) }; return }
[IO.File]::Delete($showFile)
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Alice Dashboard" Width="1080" Height="700" MinWidth="960" MinHeight="640" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" Foreground="#FFF1EF">
  <Window.Background>
    <RadialGradientBrush RadiusX="0.7" RadiusY="0.8"><GradientStop Color="#FF3D0C0E" Offset="0"/><GradientStop Color="#FF120405" Offset="1"/></RadialGradientBrush>
  </Window.Background>
  <Window.Resources>
    <Style TargetType="Border" x:Key="Card"><Setter Property="Background" Value="#33521216"/><Setter Property="BorderBrush" Value="#55FF3B3B"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="12"/><Setter Property="Padding" Value="16"/><Setter Property="Margin" Value="0,0,0,14"/></Style>
    <Style TargetType="TextBlock" x:Key="Head"><Setter Property="Foreground" Value="#FF7A70"/><Setter Property="FontSize" Value="12"/><Setter Property="Margin" Value="0,0,0,8"/></Style>
    <Style TargetType="ProgressBar"><Setter Property="Height" Value="5"/><Setter Property="Background" Value="#22FFFFFF"/><Setter Property="Foreground" Value="#FF3B3B"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Margin" Value="0,4,0,12"/></Style>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="FontSize" Value="14"/><Setter Property="Padding" Value="16,9"/><Setter Property="Margin" Value="5,0"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" Background="#33C41E1E" BorderBrush="#88FF3B3B" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#77FF3B3B"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="White"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid Margin="22">
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <Grid.ColumnDefinitions><ColumnDefinition Width="250"/><ColumnDefinition Width="*"/><ColumnDefinition Width="290"/></Grid.ColumnDefinitions>
    <StackPanel>
      <Border Style="{StaticResource Card}"><StackPanel>
        <TextBlock x:Name="Clock" FontSize="44" FontWeight="Light"/><TextBlock x:Name="Day" Foreground="#E8B4AE"/>
      </StackPanel></Border>
      <Border Style="{StaticResource Card}"><StackPanel>
        <TextBlock Style="{StaticResource Head}" Text="SYSTEM"/>
        <TextBlock x:Name="CpuText"/><ProgressBar x:Name="Cpu"/>
        <TextBlock x:Name="RamText"/><ProgressBar x:Name="Ram"/>
        <TextBlock x:Name="DiskText"/><ProgressBar x:Name="Disk"/>
      </StackPanel></Border>
      <Border Style="{StaticResource Card}"><StackPanel>
        <TextBlock Style="{StaticResource Head}" Text="TIMERS AND REMINDERS"/>
        <TextBlock x:Name="Remind" TextWrapping="Wrap" MaxHeight="190" TextTrimming="CharacterEllipsis"/>
      </StackPanel></Border>
    </StackPanel>
    <Viewbox Grid.Column="1" Margin="18,0" MaxWidth="460">
      <Grid Width="300" Height="300">
        <Ellipse x:Name="Glow" Width="250" Height="250" RenderTransformOrigin="0.5,0.5"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#99FF3B3B" Offset="0"/><GradientStop Color="#44FF3B3B" Offset="0.55"/><GradientStop Color="#00FF3B3B" Offset="1"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
        <Ellipse Width="286" Height="286" Stroke="#33FF3B3B" StrokeThickness="1"/>
        <Ellipse x:Name="Ring1" Width="272" Height="272" Stroke="#99FF3B3B" StrokeThickness="5" StrokeDashArray="0.4,1.6" RenderTransformOrigin="0.5,0.5"/>
        <Ellipse x:Name="Ring2" Width="242" Height="242" Stroke="#FFFF7A70" StrokeThickness="3" StrokeDashArray="58,20,14,20" RenderTransformOrigin="0.5,0.5"/>
        <Ellipse x:Name="Ring3" Width="214" Height="214" Stroke="#CCD62828" StrokeThickness="8" StrokeDashArray="16,3,5,3" RenderTransformOrigin="0.5,0.5"/>
        <Ellipse Width="170" Height="170" Stroke="#FFFFC2BA" StrokeThickness="2"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#FF8A1818" Offset="0"/><GradientStop Color="#FF470B0B" Offset="0.7"/><GradientStop Color="#FF681212" Offset="1"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
        <StackPanel VerticalAlignment="Center"><TextBlock Text="A L I C E" Foreground="White" FontSize="31" FontWeight="Light" HorizontalAlignment="Center"/><TextBlock x:Name="Status" Foreground="#FFC2BA" FontSize="11" HorizontalAlignment="Center" Margin="0,4,0,0"/></StackPanel>
      </Grid>
    </Viewbox>
    <Grid Grid.Column="2">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <Border Style="{StaticResource Card}"><StackPanel>
        <TextBlock Style="{StaticResource Head}" Text="MUSIC"/>
        <TextBlock x:Name="Song" FontSize="16" TextTrimming="CharacterEllipsis"/><TextBlock x:Name="Artist" Foreground="#E8B4AE" TextTrimming="CharacterEllipsis" Margin="0,2,0,12"/>
        <UniformGrid Rows="1" Margin="-5,0"><Button x:Name="Prev" Content="Back" Padding="4,8"/><Button x:Name="Play" Content="Play" Padding="4,8"/><Button x:Name="Next" Content="Next" Padding="4,8"/></UniformGrid>
      </StackPanel></Border>
      <Border Grid.Row="1" Style="{StaticResource Card}"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
        <TextBlock Style="{StaticResource Head}" Text="YOU SAID"/><TextBlock x:Name="Heard" TextWrapping="Wrap" FontSize="15" Margin="0,0,0,18"/>
        <TextBlock Style="{StaticResource Head}" Text="ALICE"/><TextBlock x:Name="Answer" TextWrapping="Wrap" FontSize="15"/>
      </StackPanel></ScrollViewer></Border>
    </Grid>
    <StackPanel Grid.Row="1" Grid.ColumnSpan="3" Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,6,0,0">
      <Button x:Name="Talk" Content="Talk to Alice"/><Button x:Name="Stop" Content="Stop"/><Button x:Name="Mic" Content="Microphone off"/><Button x:Name="OldChats" Content="Previous chats"/><Button x:Name="Settings" Content="Settings"/>
    </StackPanel>
    <Grid x:Name="ChatPage" Grid.RowSpan="2" Grid.ColumnSpan="3" Margin="-22" Visibility="Collapsed">
      <Grid.Background><RadialGradientBrush RadiusX="0.7" RadiusY="0.8"><GradientStop Color="#FF3D0C0E" Offset="0"/><GradientStop Color="#FF120405" Offset="1"/></RadialGradientBrush></Grid.Background>
      <Grid Margin="22">
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
        <Grid.ColumnDefinitions><ColumnDefinition Width="360"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <DockPanel Grid.ColumnSpan="2" Margin="-5,0,-5,16">
          <Button x:Name="ChatBack" Content="Back"/>
          <Button x:Name="ChatDelete" DockPanel.Dock="Right" Content="Delete this chat" Visibility="Hidden"/>
          <TextBlock Text="Previous chats" FontSize="24" FontWeight="Light" VerticalAlignment="Center" Margin="14,0"/>
        </DockPanel>
        <DockPanel Grid.Row="1">
          <Border DockPanel.Dock="Top" Background="#33521216" BorderBrush="#55FF3B3B" BorderThickness="1" CornerRadius="8" Margin="0,0,0,10">
            <Grid><TextBlock x:Name="FindHint" Text="Search your chats" Foreground="#D99C96" Margin="13,10" FontSize="15" IsHitTestVisible="False"/><TextBox x:Name="FindBox" AutomationProperties.Name="Search your chats" Background="Transparent" Foreground="#FFF1EF" CaretBrush="White" BorderThickness="0" Padding="10,9" FontSize="15"/></Grid>
          </Border>
          <TextBlock x:Name="ChatNone" DockPanel.Dock="Top" Foreground="#FFC2BA" FontSize="15" TextWrapping="Wrap" Margin="4,8" Visibility="Collapsed"/>
          <ListBox x:Name="ChatList" Background="Transparent" BorderThickness="0" Foreground="#FFF1EF" HorizontalContentAlignment="Stretch" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
            <ListBox.ItemContainerStyle><Style TargetType="ListBoxItem"><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem">
              <Border x:Name="B" Background="#33521216" BorderBrush="#22FF3B3B" BorderThickness="1" CornerRadius="10" Padding="12,9" Margin="0,0,6,8"><ContentPresenter/></Border>
              <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#FFFF3B3B"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="#77C41E1E"/></Trigger></ControlTemplate.Triggers>
            </ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle>
            <ListBox.ItemTemplate><DataTemplate><StackPanel><TextBlock Text="{Binding Title}" FontSize="15" TextWrapping="Wrap" MaxHeight="42" TextTrimming="CharacterEllipsis"/><TextBlock Text="{Binding Under}" FontSize="12" Foreground="#D99C96" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/></StackPanel></DataTemplate></ListBox.ItemTemplate>
          </ListBox>
        </DockPanel>
        <Border Grid.Row="1" Grid.Column="1" Style="{StaticResource Card}" Margin="14,0,0,0"><DockPanel>
          <DockPanel x:Name="SayRow" DockPanel.Dock="Bottom" Margin="0,12,0,0" Visibility="Hidden">
            <Button x:Name="SayTalk" DockPanel.Dock="Right" Content="Talk" Margin="8,0,0,0" ToolTip="Carry on with this chat by voice"/>
            <Button x:Name="SaySend" DockPanel.Dock="Right" Content="Send" Margin="8,0,0,0"/>
            <Border Background="#33521216" BorderBrush="#55FF3B3B" BorderThickness="1" CornerRadius="8">
              <Grid><TextBlock x:Name="SayHint" Text="Carry on with this chat" Foreground="#D99C96" Margin="13,10" FontSize="15" IsHitTestVisible="False"/><TextBox x:Name="SayBox" AutomationProperties.Name="Carry on with this chat" MaxLength="1000" TextWrapping="Wrap" MaxHeight="110" VerticalScrollBarVisibility="Auto" Background="Transparent" Foreground="#FFF1EF" CaretBrush="White" BorderThickness="0" Padding="10,9" FontSize="15"/></Grid>
            </Border>
          </DockPanel>
          <RichTextBox x:Name="ChatText" AutomationProperties.Name="The chat" IsReadOnly="True" Background="Transparent" Foreground="#FFF1EF" BorderThickness="0" FontSize="16" VerticalScrollBarVisibility="Auto"/>
        </DockPanel></Border>
      </Grid>
    </Grid>
  </Grid>
</Window>
'@
$win = [System.Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}; foreach ($name in 'Clock', 'Day', 'CpuText', 'Cpu', 'RamText', 'Ram', 'DiskText', 'Disk', 'Glow', 'Ring1', 'Ring2', 'Ring3', 'Status', 'Song', 'Artist', 'Prev', 'Play', 'Next', 'Heard', 'Answer', 'Remind', 'Talk', 'Stop', 'Mic', 'Settings', 'OldChats', 'ChatPage', 'ChatBack', 'ChatDelete', 'FindHint', 'FindBox', 'ChatNone', 'ChatList', 'ChatText', 'SayRow', 'SayTalk', 'SaySend', 'SayHint', 'SayBox') { $ui[$name] = $win.FindName($name) }
$icon = Join-Path $pictureFolder 'Alice.ico'; if (Test-Path -LiteralPath $icon) { $win.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create([Uri]$icon, 'None', 'OnLoad') }
$spin = foreach ($name in 'Ring1', 'Ring2', 'Ring3') { $r = New-Object System.Windows.Media.RotateTransform; $ui[$name].RenderTransform = $r; $r }
$glowScale = New-Object System.Windows.Media.ScaleTransform 1, 1; $ui.Glow.RenderTransform = $glowScale

$statusFile = Join-Path $workFolder 'status.json'; $signals = Join-Path $workFolder 'signals'
$S = @{ angle = 0.0; last = Get-Date; slow = [datetime]::MinValue; mode = 'offline'; seen = [datetime]::MinValue; running = $false; cpu = $null }
try { $S.cpu = New-Object System.Diagnostics.PerformanceCounter 'Processor', '% Processor Time', '_Total'; [void]$S.cpu.NextValue() } catch { }
$computer = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
$drive = New-Object System.IO.DriveInfo $env:SystemDrive

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$managerType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
$songType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
function Wait-Short($operation, [type]$type) { $t = $asTask.MakeGenericMethod($type).Invoke($null, @($operation)); if ($t.Wait(400)) { return $t.Result }; throw 'slow' }
function Get-Player { return (Wait-Short ($managerType::RequestAsync()) $managerType).GetCurrentSession() }
function Update-Music {
    try {
        $player = Get-Player
        if (-not $player) { $ui.Song.Text = 'Nothing playing'; $ui.Artist.Text = 'Open Spotify to start'; $ui.Play.Content = 'Play'; return }
        $song = Wait-Short ($player.TryGetMediaPropertiesAsync()) $songType
        $ui.Song.Text = $song.Title; $ui.Artist.Text = $song.Artist
        $ui.Play.Content = if ("$($player.GetPlaybackInfo().PlaybackStatus)" -eq 'Playing') { 'Pause' } else { 'Play' }
    } catch { }   # busy: shown again in two seconds
}
function Invoke-Music([string]$what) {
    try {
        $player = Get-Player; if (-not $player) { return }
        [void](Wait-Short $(switch ($what) { 'prev' { $player.TrySkipPreviousAsync() } 'play' { $player.TryTogglePlayPauseAsync() } 'next' { $player.TrySkipNextAsync() } }) ([bool]))
    } catch { }
    $S.slow = (Get-Date).AddSeconds(-1.5)
}
function Test-Alice { $m = $null; $found = [System.Threading.Mutex]::TryOpenExisting('AlicePopup', [ref]$m); if ($m) { $m.Dispose() }; return $found }
function Send-Signal([string]$name) { if ($S.running) { [void][IO.Directory]::CreateDirectory($signals); [IO.File]::WriteAllText((Join-Path $signals $name), '') } }
function Start-Part([string]$file) { Start-Process powershell.exe "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot $file)`"" -WindowStyle Hidden }

function Update-Slow {
    $now = Get-Date; $ui.Clock.Text = $now.ToString('HH:mm'); $ui.Day.Text = $now.ToString('dddd d MMMM', [cultureinfo]'en-GB')
    if ($S.cpu) { $v = [math]::Round($S.cpu.NextValue()); $ui.CpuText.Text = "Processor  $v%"; $ui.Cpu.Value = $v }
    $v = [math]::Round(100 * (1 - $computer.AvailablePhysicalMemory / $computer.TotalPhysicalMemory)); $ui.RamText.Text = "Memory  $v%"; $ui.Ram.Value = $v
    $ui.DiskText.Text = "Drive $($env:SystemDrive)  $([math]::Round($drive.AvailableFreeSpace / 1GB)) GB free"; $ui.Disk.Value = 100 * (1 - $drive.AvailableFreeSpace / $drive.TotalSize)
    $S.running = Test-Alice
    $ui.Talk.Content = if ($S.running) { 'Talk to Alice' } else { 'Start Alice' }
    Update-Music
}
function Update-Status {
    if (-not $S.running) { $S.mode = 'offline'; return }
    $written = [IO.File]::GetLastWriteTimeUtc($statusFile); if ($written -eq $S.seen) { return }
    try {
        $now = [IO.File]::ReadAllText($statusFile) | ConvertFrom-Json; $S.seen = $written; $S.mode = if ($now.paused) { 'paused' } else { $now.mode }
        if ($now.heard) { $ui.Heard.Text = $now.heard }; if ($now.answer) { $ui.Answer.Text = $now.answer }
        $ui.Mic.Content = if ($now.paused) { 'Microphone on' } else { 'Microphone off' }
    } catch { }   # half-written: read again next time
}
# What Alice.ps1 keeps in reminders.json. Only shown here; she sets, rings and cancels them.
$remindFile = Join-Path $dataFolder 'reminders.json'; $S.remindTime = [datetime]::MinValue; $S.reminders = @(); $S.remindSecond = -1
function Update-Remind {
    $now = Get-Date; if ($now.Second -eq $S.remindSecond) { return }; $S.remindSecond = $now.Second
    $time = [IO.File]::GetLastWriteTimeUtc($remindFile)
    if ($time -ne $S.remindTime) {
        $list = if ([IO.File]::Exists($remindFile)) { [IO.File]::ReadAllText($remindFile) | ConvertFrom-Json }
        $S.reminders = @(foreach ($r in $list) { @{ timer = $r.kind -eq 'timer'; text = [string]$r.text; at = [datetime]::ParseExact($r.at, 'yyyy-MM-ddTHH:mm:ss', [cultureinfo]::InvariantCulture) } }); $S.remindTime = $time
    }
    $lines = @(foreach ($r in ($S.reminders | Select-Object -First 5)) {
        if ($r.timer) { $left = $r.at - $now; if ($left.Ticks -lt 0) { $left = [timespan]::Zero }; "$(if ($left.TotalHours -ge 1) { "$([math]::Floor($left.TotalHours)):" })$($left.ToString('mm\:ss'))  $(if ($r.text) { $r.text } else { 'Timer' })" }
        else { "$(if ($r.at.Date -eq $now.Date) { $r.at.ToString('HH:mm') } else { $r.at.ToString('ddd d MMM HH:mm', [cultureinfo]'en-GB') })  $($r.text)" }
    })
    if ($S.reminders.Count -gt 5) { $lines += "and $($S.reminders.Count - 5) more" }
    $ui.Remind.Text = if ($lines.Count) { $lines -join "`n" } else { 'None. Try "Hey Alice, set a timer for 10 minutes".' }
}
function Update-Look {
    $now = Get-Date; $step = [math]::Min(0.2, ($now - $S.last).TotalSeconds); $S.last = $now
    $S.angle += $step * $(switch ($S.mode) { 'thinking' { 150 } 'speaking' { 60 } 'reminding' { 60 } 'listening' { 40 } 'offline' { 3 } 'paused' { 5 } default { 14 } })
    $spin[0].Angle = $S.angle * 0.35; $spin[1].Angle = -$S.angle; $spin[2].Angle = $S.angle * 0.7
    $t = $now.TimeOfDay.TotalSeconds; $k = if ($S.mode -in 'speaking', 'reminding') { 0.3 * (0.5 + 0.5 * [math]::Sin($t * 9) * [math]::Cos($t * 3.7)) } else { 0.1 * (0.5 + 0.5 * [math]::Sin($t * 2.2)) }
    $glowScale.ScaleX = $glowScale.ScaleY = 1 + $k
    $ui.Status.Text = switch ($S.mode) { 'offline' { 'OFFLINE' } 'paused' { 'MICROPHONE OFF' } 'greeting' { 'ONLINE' } 'listening' { 'LISTENING' } 'thinking' { 'THINKING' } 'speaking' { 'SPEAKING' } 'reminding' { 'REMINDER' } default { 'STANDING BY' } }
}
# ---- Previous chats: what the pop-up and the phone asked, as Alice.ps1 keeps it in chats.txt ----
$chatFile = Join-Path $dataFolder 'chats.txt'
function Read-Said {
    $at = $null; $question = $null; $chat = ''
    if (-not (Test-Path -LiteralPath $chatFile)) { return }
    foreach ($line in [IO.File]::ReadAllLines($chatFile)) {
        if ($line.StartsWith('At: ')) { $at = $line.Substring(4); $chat = '' }
        elseif ($line.StartsWith('Chat: ')) { $chat = $line.Substring(6).Trim() }
        elseif ($line.StartsWith('User: ')) { $question = $line.Substring(6) }
        elseif ($line.StartsWith('Claude: ') -and $null -ne $question) {
            # Two spaces end a command line in her answer. In the oldest chats that end was not saved, so only the beginning is taken off.
            $said = ($line.Substring(8) -replace '\b(?:DO|PHONE): *\w+ *\| *.*?  ', '' -replace '\b(?:DO|PHONE): *\w+ *\| *', '' -replace ' +', ' ').Trim()
            $time = [datetime]::MinValue; if ($at) { [void][datetime]::TryParseExact($at, 'yyyy-MM-dd HH:mm', [cultureinfo]::InvariantCulture, 'None', [ref]$time) }
            [pscustomobject]@{ At = $time; Question = $question; Answer = $(if ($said) { $said } else { 'Done.' }); Chat = $chat; Key = "$at|$question"; Line = $line.Substring(8); Raw = "$(if ($at) { "At: $at`r`n" })$(if ($chat) { "Chat: $chat`r`n" })User: $question`r`n$line`r`n" }
            $at = $null; $question = $null; $chat = ''
        }
    }
}
# Every question is saved with the id of its chat. Older ones have none: there, questions within ten minutes of each other are one chat, and its id is made
# from its first question. The chat used last comes first. Phone app\link.js (chats) makes the same groups and ids.
$sha = [System.Security.Cryptography.SHA256]::Create()
function Get-OldId($s) { return 'o' + ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s.Key))) -replace '-', '').Substring(0, 16).ToLowerInvariant() }
function Get-Chats {
    $groups = New-Object System.Collections.ArrayList; $byId = @{}; $last = $null; $lastGroup = $null; $n = 0
    foreach ($s in @(Read-Said)) {
        $g = $null
        if ($s.Chat) { $g = $byId[$s.Chat] }
        elseif ($last -and $s.At -ne [datetime]::MinValue -and [math]::Abs(($s.At - $last.At).TotalMinutes) -le 10) { $g = $lastGroup }
        if (-not $g) { $g = @{ id = $(if ($s.Chat) { $s.Chat } else { Get-OldId $s }); said = (New-Object System.Collections.ArrayList) }; [void]$groups.Add($g); if (-not $byId.ContainsKey($g.id)) { $byId[$g.id] = $g } }
        [void]$g.said.Add($s); $g.order = $n++
        if (-not $s.Chat) { $last = $s; $lastGroup = $g }
    }
    foreach ($g in ($groups | Sort-Object { -$_.order })) {
        $c = $g.said; $end = $c[$c.Count - 1].At
        $when = if ($end -eq [datetime]::MinValue) { 'Older chat, no date saved' } else { $end.ToString('ddd d MMM yyyy, HH:mm', [cultureinfo]'en-GB') }
        [pscustomobject]@{ Id = $g.id; Title = $c[0].Question; Under = "$when$(if ($c.Count -gt 1) { "  -  $($c.Count) questions" })"; Said = $c; Text = (($c | ForEach-Object { "$($_.Question)`n$($_.Answer)" }) -join "`n").ToLowerInvariant() }
    }
}
function Show-Found([string]$Keep) {   # $Keep: the id of the chat that stays selected
    $words = @($ui.FindBox.Text.ToLowerInvariant() -split '\s+' | Where-Object { $_ }); $ui.FindHint.Visibility = if ($ui.FindBox.Text) { 'Collapsed' } else { 'Visible' }
    $found = @(foreach ($c in $S.chats) { $good = $true; foreach ($w in $words) { if (-not $c.Text.Contains($w)) { $good = $false; break } }; if ($good) { $c } })
    $ui.ChatList.ItemsSource = [object[]]$found
    $ui.ChatNone.Text = if ($words.Count) { 'Nothing found.' } else { 'No chats are saved yet. You can switch saving on in Settings, under Chats.' }
    $ui.ChatNone.Visibility = if ($found.Count) { 'Collapsed' } else { 'Visible' }
    if ($found.Count) { $pick = @($found | Where-Object { $Keep -and $_.Id -eq $Keep })[0]; if (-not $pick) { $pick = $found[0] }; $ui.ChatList.SelectedItem = $pick; $ui.ChatList.ScrollIntoView($pick) }
}
function Show-Chat {
    $c = $ui.ChatList.SelectedItem; $doc = New-Object System.Windows.Documents.FlowDocument; $doc.PagePadding = New-Object System.Windows.Thickness 0
    $ui.ChatDelete.Visibility = $ui.SayRow.Visibility = if ($c) { 'Visible' } else { 'Hidden' }
    if ($c -and $S.using -and $S.using -ne $c.Id) { Stop-Using }   # another chat: Alice is back to normal
    if ($c) { foreach ($s in (Get-Shown $c)) { foreach ($part in @('You', $s.Question, '#FF7A70', 10), @('Alice', $s.Answer, '#FF7A70', 24)) {
        $p = New-Object System.Windows.Documents.Paragraph; $p.Margin = New-Object System.Windows.Thickness 0, 0, 0, $part[3]
        $who = New-Object System.Windows.Documents.Run $part[0]; $who.FontSize = 12; $who.Foreground = $part[2]
        $p.Inlines.Add($who); $p.Inlines.Add((New-Object System.Windows.Documents.LineBreak)); $p.Inlines.Add((New-Object System.Windows.Documents.Run $part[1])); $doc.Blocks.Add($p)
    } } }
    $ui.ChatText.Document = $doc; $ui.ChatText.ScrollToEnd()
}
# ---- Carrying on with an old chat ----
# Messages go to Alice.ps1 as files that only this Windows account can read (see "Old chats on the dashboard" there).
$S.using = ''; $S.wait = $null; $S.fresh = New-Object System.Collections.ArrayList; $S.asks = [datetime]::UtcNow.Ticks; $S.chatTime = [datetime]::MinValue
function Send-Chat($message) {
    $S.asks++; $file = Join-Path $signals "chat-ask-$($S.asks)"; [void][IO.Directory]::CreateDirectory($signals)
    $text = ConvertFrom-SecureString (ConvertTo-SecureString ($message | ConvertTo-Json -Compress -Depth 5) -AsPlainText -Force)
    [IO.File]::WriteAllText("$file.new", $text); [IO.File]::Move("$file.new", $file); return "$($S.asks)"
}
# The last questions and answers of a chat, as they were saved. What an email said is never in there.
function Get-Said($chat) {
    $list = New-Object System.Collections.ArrayList; $size = 0
    for ($i = $chat.Said.Count - 1; $i -ge 0 -and $list.Count -lt 20; $i--) {
        $s = $chat.Said[$i]; $size += $s.Question.Length + $s.Line.Length; if ($size -gt 24000) { break }
        $list.Insert(0, @{ q = $s.Question; a = $s.Line })
    }
    return , $list.ToArray()
}
# What the chat looks like: what was saved, with the answers of just now as she really gave them, and the message still being answered.
function Get-Shown($chat) {
    $left = New-Object System.Collections.ArrayList; foreach ($f in $S.fresh) { if ($f.chat -eq $chat.Id) { [void]$left.Add($f) } }
    foreach ($s in $chat.Said) {
        $f = @($left | Where-Object { $_.text -eq $s.Question -and $s.At -ge $_.since })[0]
        if ($f) { $left.Remove($f); @{ Question = $s.Question; Answer = $f.answer } } else { @{ Question = $s.Question; Answer = $s.Answer } }
    }
    foreach ($f in $left) { @{ Question = $f.text; Answer = $f.answer } }
    if ($S.wait -and $S.wait.chat -eq $chat.Id) { @{ Question = $S.wait.text; Answer = '...' } }
}
function Update-Say { $ui.SaySend.IsEnabled = $ui.SayTalk.IsEnabled = -not $S.wait; $ui.SaySend.Opacity = $ui.SayTalk.Opacity = $(if ($S.wait) { 0.5 } else { 1 }) }
function Send-Said {
    $c = $ui.ChatList.SelectedItem; $text = ($ui.SayBox.Text -replace '\s+', ' ').Trim()
    if (-not $c -or -not $text -or $S.wait) { return }
    if (-not (Test-Alice)) { [void][System.Windows.MessageBox]::Show($win, 'Alice is not running. Press Back, then Start Alice, and try again.', 'Alice'); return }
    $now = Get-Date; $id = Send-Chat @{ do = 'ask'; chat = $c.Id; text = $text; earlier = (Get-Said $c) }
    $S.using = $c.Id; $S.wait = @{ id = $id; chat = $c.Id; text = $text; since = $now.Date.AddHours($now.Hour).AddMinutes($now.Minute); sent = $now }
    $ui.SayBox.Text = ''; Update-Say; Show-Chat
}
function Start-Said {
    $c = $ui.ChatList.SelectedItem; if (-not $c -or $S.wait) { return }
    if (-not (Test-Alice)) { [void][System.Windows.MessageBox]::Show($win, 'Alice is not running. Press Back, then Start Alice, and try again.', 'Alice'); return }
    [void](Send-Chat @{ do = 'talk'; chat = $c.Id; earlier = (Get-Said $c) }); $S.using = $c.Id
}
function Stop-Using { if ($S.using) { $S.using = ''; if (Test-Alice) { [void](Send-Chat @{ do = 'leave' }) } } }
function Update-Chat {
    $new = $false
    if ($S.wait) {
        $file = Join-Path $signals "chat-reply-$($S.wait.id)"; $answer = $null
        if ([IO.File]::Exists($file)) {
            try { $answer = ((New-Object System.Net.NetworkCredential '', (ConvertTo-SecureString ([IO.File]::ReadAllText($file)))).Password | ConvertFrom-Json).say } catch { $answer = 'Sorry, the answer did not arrive properly.' }
            [IO.File]::Delete($file)
        } elseif (((Get-Date) - $S.wait.sent).TotalSeconds -gt 140 -or (-not $S.running -and ((Get-Date) - $S.wait.sent).TotalSeconds -gt 6)) { $answer = 'Sorry, no answer came. Check that Alice is running and try again.' }
        if ($null -ne $answer) { $S.wait.answer = $answer; [void]$S.fresh.Add($S.wait); $S.wait = $null; Update-Say; $new = $true }
    }
    if ($ui.ChatPage.Visibility -ne 'Visible') { return }
    $time = [IO.File]::GetLastWriteTimeUtc($chatFile)
    if ($new -or $time -ne $S.chatTime) { $S.chatTime = $time; $keep = $ui.ChatList.SelectedItem.Id; $S.chats = @(Get-Chats); Show-Found $keep }   # also what was said by voice
}
$ui.SaySend.add_Click({ Send-Said; [void]$ui.SayBox.Focus() }); $ui.SayTalk.add_Click({ Start-Said })
$ui.SayBox.add_TextChanged({ $ui.SayHint.Visibility = if ($ui.SayBox.Text) { 'Collapsed' } else { 'Visible' } })
$ui.SayBox.add_PreviewKeyDown({ if ($_.Key -eq 'Return') { $_.Handled = $true; Send-Said } })
function Open-Chats { $S.chatTime = [IO.File]::GetLastWriteTimeUtc($chatFile); $S.chats = @(Get-Chats); $ui.FindBox.Text = ''; Show-Found; $ui.ChatPage.Visibility = 'Visible'; [void]$ui.FindBox.Focus() }
function Close-Chats { Stop-Using; $ui.ChatPage.Visibility = 'Collapsed'; [void]$ui.OldChats.Focus() }
function Remove-Chat($chat) {
    $gone = New-Object System.Collections.ArrayList; foreach ($s in $chat.Said) { [void]$gone.Add($s.Raw) }
    $keep = -join @(foreach ($s in @(Read-Said)) { $i = $gone.IndexOf($s.Raw); if ($i -ge 0) { $gone.RemoveAt($i) } else { $s.Raw } })   # read again, as Alice may have added something
    [IO.File]::WriteAllText("$chatFile.new", $keep); [IO.File]::Copy("$chatFile.new", $chatFile, $true); [IO.File]::Delete("$chatFile.new")
}
$ui.OldChats.add_Click({ try { Open-Chats } catch { [void][System.Windows.MessageBox]::Show($win, "The chats could not be opened: $($_.Exception.Message)", 'Alice') } })
$ui.ChatBack.add_Click({ Close-Chats }); $ui.FindBox.add_TextChanged({ Show-Found }); $ui.ChatList.add_SelectionChanged({ Show-Chat })
. (Join-Path $PSScriptRoot 'AliceSettings.ps1') -Page   # the settings page
# Another click on a settings shortcut: this window comes to the front with the settings open.
function Show-Asked {
    if (-not [IO.File]::Exists($showFile)) { return }
    $name = [IO.File]::ReadAllText($showFile); [IO.File]::Delete($showFile)
    if ($win.WindowState -eq 'Minimized') { $win.WindowState = $(if ($S.full) { 'Maximized' } else { 'Normal' }) }
    $win.Topmost = $true; [void]$win.Activate(); $win.Topmost = $false
    if ($ui.ChatPage.Visibility -eq 'Visible') { Close-Chats }; Open-Settings $name
}
# F11: full screen on the monitor the window is on, with everything larger, and back. Esc also goes back.
$S.full = $false; $S.before = 'Normal'; $zoom = New-Object System.Windows.Media.ScaleTransform 1, 1; $win.Content.LayoutTransform = $zoom
function Update-Zoom { $zoom.ScaleX = $zoom.ScaleY = $(if ($S.full) { [math]::Max(1.0, [math]::Min($win.ActualWidth / 1080, $win.ActualHeight / 700)) } else { 1 }) }
function Switch-Full {
    if ($S.full) { $S.full = $false; $win.WindowState = 'Normal'; $win.WindowStyle = 'SingleBorderWindow'; $win.ResizeMode = 'CanResize'; $win.WindowState = $S.before }
    else {
        $S.before = if ($win.WindowState -eq 'Maximized') { 'Maximized' } else { 'Normal' }; $S.full = $true
        $win.WindowState = 'Normal'; $win.WindowStyle = 'None'; $win.ResizeMode = 'NoResize'; $win.WindowState = 'Maximized'   # without a border, maximized covers the taskbar too
    }
    Update-Zoom
}
$win.add_SizeChanged({ Update-Zoom })
$win.add_PreviewKeyDown({
    if ($_.Key -eq 'F11') { $_.Handled = $true; if (-not $_.IsRepeat) { Switch-Full } }
    elseif ($_.Key -eq 'Escape' -and (Test-SettingsOpen)) { if (-not $set.Voice.IsDropDownOpen -and -not $set.Style.IsDropDownOpen) { $_.Handled = $true; Close-Settings } }
    elseif ($_.Key -eq 'Escape' -and $ui.ChatPage.Visibility -eq 'Visible') { $_.Handled = $true; Close-Chats }
    elseif ($_.Key -eq 'Escape' -and $S.full) { $_.Handled = $true; Switch-Full }
})
$ui.ChatDelete.add_Click({
    $c = $ui.ChatList.SelectedItem
    if (-not $c -or [System.Windows.MessageBox]::Show($win, 'Delete this chat from your PC? This cannot be undone.', 'Alice', 'YesNo', 'Warning') -ne 'Yes') { return }
    try { Stop-Using; Remove-Chat $c; foreach ($f in @($S.fresh | Where-Object { $_.chat -eq $c.Id })) { $S.fresh.Remove($f) }; $S.chats = @(Get-Chats); Show-Found } catch { [void][System.Windows.MessageBox]::Show($win, "That did not work: $($_.Exception.Message)", 'Alice') }
})
$ui.Heard.Text = 'Say "Hey Alice", or press Talk to Alice.'; $ui.Answer.Text = '...'
$ui.Talk.add_Click({ if ($S.running) { Send-Signal 'talk' } else { Start-Part 'Alice.ps1' } })
$ui.Stop.add_Click({ Send-Signal 'stop' }); $ui.Mic.add_Click({ Send-Signal 'mic' }); $ui.Settings.add_Click({ try { Open-Settings } catch { [void][System.Windows.MessageBox]::Show($win, "The settings could not be opened: $($_.Exception.Message)", 'Alice') } })
$ui.Prev.add_Click({ Invoke-Music 'prev' }); $ui.Play.add_Click({ Invoke-Music 'play' }); $ui.Next.add_Click({ Invoke-Music 'next' })

$timer = New-Object System.Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromMilliseconds(40)
$timer.add_Tick({ try { if (((Get-Date) - $S.slow).TotalSeconds -ge 2) { $S.slow = Get-Date; Update-Slow }; Update-Status; Update-Remind; Update-Look; Update-Chat; Update-Settings; Show-Asked } catch { $S.problem = $_.Exception.Message } })
if ($Picture) {
    $win.WindowStartupLocation = 'Manual'; $win.Left = $Left; if ($Full) { $win.Top = 100 }; $win.ShowActivated = $false; $win.ShowInTaskbar = $false; $win.Show(); $timer.Start()
    $press = { param($key) $e = New-Object System.Windows.Input.KeyEventArgs ([System.Windows.Input.Keyboard]::PrimaryDevice), ([System.Windows.PresentationSource]::FromVisual($win)), 0, ([System.Windows.Input.Key]$key); $e.RoutedEvent = [System.Windows.Input.Keyboard]::PreviewKeyDownEvent; $win.RaiseEvent($e); $win.UpdateLayout(); "$key -> full: $($S.full), $($win.WindowState), $($win.WindowStyle), $([int]$win.ActualWidth) x $([int]$win.ActualHeight), zoom $([math]::Round($zoom.ScaleX, 2))" }
    if ($Full) { & $press 'F11'; & $press 'Escape'; & $press 'F11'; & $press 'F11'; & $press 'F11' }
    if ($Settings) { Open-Settings $Settings }
    if ($Chats) { Open-Chats; $ui.FindBox.Text = $Find; "chats: $($S.chats.Count), found: $($ui.ChatList.Items.Count), questions in the first: $($ui.ChatList.SelectedItem.Said.Count)" }
    if ($Say) { $ui.SayBox.Text = $Say; Send-Said; $until = (Get-Date).AddSeconds(100); while ($S.wait -and (Get-Date) -lt $until) { $win.Dispatcher.Invoke([action]{ }, 'Background'); Start-Sleep -Milliseconds 100 }; "answer: $($S.fresh[0].answer)"; "in the chat now: $($ui.ChatList.SelectedItem.Said.Count) saved, $(@(Get-Shown $ui.ChatList.SelectedItem).Count) shown" }
    $stop = New-Object System.Windows.Threading.DispatcherTimer; $stop.Interval = [TimeSpan]::FromSeconds(4)
    $stop.add_Tick({
        $stop.Stop(); $timer.Stop(); $w = [int]($win.Content.ActualWidth * $zoom.ScaleX) + 44; $h = [int]($win.Content.ActualHeight * $zoom.ScaleY) + 44
        $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap $w, $h, 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32); $bmp.Render($win)
        $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp)); $f = [IO.File]::Create($Picture); try { $enc.Save($f) } finally { $f.Close() }
        $win.Close()
    })
    $stop.Start(); $win.add_Closed({ $win.Dispatcher.InvokeShutdown() }); [System.Windows.Threading.Dispatcher]::Run()
    "running: $($S.running) | mode: $($S.mode) | song shown: $([bool]$ui.Song.Text) | problem: $($S.problem)"
} else { if ($Settings) { $win.add_ContentRendered({ if (-not (Test-SettingsOpen)) { Open-Settings $Settings } }) }; $timer.Start(); [void]$win.ShowDialog(); $timer.Stop(); if ($conf.classic) { $conf.classic.Dispose() } }
