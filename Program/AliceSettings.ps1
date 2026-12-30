# The Settings page of Alice's dashboard. AliceDashboard.ps1 loads this file; started by itself, it opens the dashboard on that page.
# Choices are written to settings.json, which the pop-up (Alice.ps1) picks up by itself.
param([switch]$Page)
if (-not $Page) { Start-Process powershell.exe "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot 'AliceDashboard.ps1')`" -Settings Voice" -WindowStyle Hidden; return }

$settingsXaml = @'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Margin="-22" Visibility="Collapsed">
  <Grid.Background><RadialGradientBrush RadiusX="0.7" RadiusY="0.8"><GradientStop Color="#FF3D0C0E" Offset="0"/><GradientStop Color="#FF120405" Offset="1"/></RadialGradientBrush></Grid.Background>
  <Grid.Resources>
    <Style TargetType="Border" x:Key="Box"><Setter Property="Background" Value="#33521216"/><Setter Property="BorderBrush" Value="#44FF3B3B"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="12"/><Setter Property="Padding" Value="20,16"/><Setter Property="Margin" Value="0,0,0,14"/></Style>
    <Style TargetType="TextBlock" x:Key="Name"><Setter Property="FontSize" Value="16"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style TargetType="TextBlock" x:Key="Note"><Setter Property="FontSize" Value="13"/><Setter Property="Foreground" Value="#E8B4AE"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,4,0,0"/></Style>
    <Style TargetType="TextBlock" x:Key="State"><Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="#FFC2BA"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="FontSize" Value="15"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,6"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="B" Background="Transparent" BorderBrush="Transparent" BorderThickness="1" CornerRadius="10" Padding="14,12"><StackPanel Orientation="Horizontal"><TextBlock Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="17" Foreground="#FF7A70" Width="32" VerticalAlignment="Center"/><ContentPresenter VerticalAlignment="Center"/></StackPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#33C41E1E"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#77C41E1E"/><Setter TargetName="B" Property="BorderBrush" Value="#88FF3B3B"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="White"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Margin" Value="20,0,0,0"/><Setter Property="DockPanel.Dock" Value="Right"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Border x:Name="B" Width="50" Height="28" CornerRadius="14" Background="#33000000" BorderBrush="#99FF7A70" BorderThickness="1"><Ellipse x:Name="K" Width="18" Height="18" Fill="#E8B4AE" HorizontalAlignment="Left" Margin="4,0"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#FFD62828"/><Setter TargetName="K" Property="Fill" Value="White"/><Setter TargetName="K" Property="HorizontalAlignment" Value="Right"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="White"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="FontSize" Value="14"/><Setter Property="Padding" Value="16,9"/><Setter Property="Margin" Value="0,0,10,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="HorizontalAlignment" Value="Left"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" Background="#33C41E1E" BorderBrush="#88FF3B3B" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#77FF3B3B"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="White"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#33000000"/><Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="CaretBrush" Value="White"/><Setter Property="BorderBrush" Value="#88FF3B3B"/><Setter Property="FontSize" Value="15"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost" Focusable="False"/></Border><ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="White"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="PasswordBox"><Setter Property="Background" Value="#33000000"/><Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="CaretBrush" Value="White"/><Setter Property="BorderBrush" Value="#88FF3B3B"/><Setter Property="FontSize" Value="15"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost" Focusable="False"/></Border><ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="White"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="Slider">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Height" Value="26"/><Setter Property="Margin" Value="0,8,0,0"/><Setter Property="IsMoveToPointEnabled" Value="True"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider"><Grid>
        <Border Height="6" CornerRadius="3" Background="#44FFFFFF" VerticalAlignment="Center"/>
        <Track x:Name="PART_Track">
          <Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Focusable="False"><RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"><Border Height="6" CornerRadius="3" Background="#FFD62828" VerticalAlignment="Center"/></Border></ControlTemplate></RepeatButton.Template></RepeatButton></Track.DecreaseRepeatButton>
          <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Focusable="False"><RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></RepeatButton.Template></RepeatButton></Track.IncreaseRepeatButton>
          <Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Width="20" Height="20" Fill="White" Stroke="#FFFF3B3B" StrokeThickness="4"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
        </Track>
      </Grid></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="10"/><Setter Property="MinWidth" Value="10"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Grid Background="Transparent"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="#88FF7A70" CornerRadius="3" Margin="2,0"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem"><Border x:Name="B" Background="Transparent" CornerRadius="6" Padding="10,8" Margin="4,1"><ContentPresenter/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="#55C41E1E"/></Trigger><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="B" Property="Background" Value="#AAC41E1E"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="#FFF1EF"/><Setter Property="FontSize" Value="15"/><Setter Property="Margin" Value="0,10,0,0"/><Setter Property="MaxDropDownHeight" Value="330"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox"><Grid>
        <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"><ToggleButton.Template><ControlTemplate TargetType="ToggleButton"><Border Background="#33000000" CornerRadius="8"><Path Data="M0,0 L5,5 L10,0" Stroke="#FFC2BA" StrokeThickness="2" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,14,0"/></Border></ControlTemplate></ToggleButton.Template></ToggleButton>
        <Border x:Name="E" BorderBrush="#88FF3B3B" BorderThickness="1" CornerRadius="8" IsHitTestVisible="False"/>
        <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" Margin="14,10,38,10" VerticalAlignment="Center"/>
        <Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Placement="Bottom" Focusable="False"><Border Background="#FF2A0A0B" BorderBrush="#AAFF3B3B" BorderThickness="1" CornerRadius="8" Padding="0,4" Margin="0,4,0,0" MinWidth="{TemplateBinding ActualWidth}" MaxHeight="{TemplateBinding MaxDropDownHeight}"><ScrollViewer VerticalScrollBarVisibility="Auto"><ItemsPresenter KeyboardNavigation.DirectionalNavigation="Contained"/></ScrollViewer></Border></Popup>
      </Grid>
        <ControlTemplate.Triggers><Trigger Property="IsKeyboardFocusWithin" Value="True"><Setter TargetName="E" Property="BorderBrush" Value="White"/></Trigger><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="E" Property="BorderBrush" Value="#FFFF3B3B"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Grid.Resources>
  <Grid Margin="22">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
    <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <DockPanel Grid.ColumnSpan="2" Margin="0,0,0,18">
      <Button x:Name="Back" Content="Back"/>
      <TextBlock DockPanel.Dock="Right" Text="Changes are saved by themselves" Foreground="#E8B4AE" FontSize="13" VerticalAlignment="Center"/>
      <TextBlock Text="Settings" FontSize="24" FontWeight="Light" VerticalAlignment="Center" Margin="9,0"/>
    </DockPanel>
    <StackPanel Grid.Row="1">
      <RadioButton x:Name="GoVoice" GroupName="Go" Tag="&#xE767;" Content="Voice"/>
      <RadioButton x:Name="GoKeys" GroupName="Go" Tag="&#xE8D7;" Content="API keys"/>
      <RadioButton x:Name="GoHearing" GroupName="Go" Tag="&#xE720;" Content="Hearing"/>
      <RadioButton x:Name="GoChats" GroupName="Go" Tag="&#xE8BD;" Content="Chats"/>
      <RadioButton x:Name="GoPhone" GroupName="Go" Tag="&#xE8EA;" Content="Phone"/>
    </StackPanel>
    <ScrollViewer x:Name="Scroll" Grid.Row="1" Grid.Column="1" Margin="22,0,0,0" VerticalScrollBarVisibility="Auto"><Grid Margin="0,0,12,0">

      <StackPanel x:Name="InVoice">
        <Border Style="{StaticResource Box}"><StackPanel>
          <TextBlock Style="{StaticResource Name}" Text="Quick picks"/><TextBlock Style="{StaticResource Note}" Text="Sets the voice, speed, pitch and personality in one go."/>
          <WrapPanel Margin="0,12,0,0"><Button x:Name="PickClaude" Content="Friendly"/><Button x:Name="PickButler" Content="British butler (Jarvis style)"/></WrapPanel>
        </StackPanel></Border>
        <Border Style="{StaticResource Box}"><StackPanel>
          <DockPanel><Button x:Name="Try" DockPanel.Dock="Right" Content="Hear it" Margin="16,0,0,0" VerticalAlignment="Top"/><StackPanel><TextBlock Style="{StaticResource Name}" Text="Her voice"/><TextBlock x:Name="TryState" Style="{StaticResource Note}" Text="Add an ElevenLabs key under API keys to get more of them."/></StackPanel></DockPanel>
          <ComboBox x:Name="Voice" AutomationProperties.Name="Her voice"/>
          <Grid Margin="0,18,0,0"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="28"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <StackPanel><TextBlock x:Name="RateLabel" Style="{StaticResource Name}"/><Slider x:Name="Rate" AutomationProperties.Name="Speed" Minimum="0.7" Maximum="1.6" SmallChange="0.05" LargeChange="0.1" TickFrequency="0.05" IsSnapToTickEnabled="True"/></StackPanel>
            <StackPanel Grid.Column="2"><TextBlock x:Name="PitchLabel" Style="{StaticResource Name}"/><Slider x:Name="Pitch" AutomationProperties.Name="Pitch" Minimum="0.6" Maximum="1.4" SmallChange="0.05" LargeChange="0.1" TickFrequency="0.05" IsSnapToTickEnabled="True"/></StackPanel>
          </Grid>
          <TextBlock x:Name="PitchNote" Style="{StaticResource Note}" Text="Pitch only changes the Windows voices, not the online ones."/>
        </StackPanel></Border>
        <Border Style="{StaticResource Box}"><Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="28"/><ColumnDefinition/></Grid.ColumnDefinitions>
          <StackPanel><TextBlock Style="{StaticResource Name}" Text="Personality"/><ComboBox x:Name="Style" AutomationProperties.Name="Personality"/></StackPanel>
          <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource Name}" Text="What she calls you"/><TextBox x:Name="CallMe" AutomationProperties.Name="What she calls you" Margin="0,10,0,0" MaxLength="30"/><TextBlock Style="{StaticResource Note}" Text="Optional: sir, boss or your name."/></StackPanel>
        </Grid></Border>
      </StackPanel>

      <StackPanel x:Name="InKeys" Visibility="Collapsed">
        <Border Style="{StaticResource Box}"><StackPanel><DockPanel><ComboBox x:Name="Brain" DockPanel.Dock="Right" Width="170" Margin="16,0,0,0" AutomationProperties.Name="Who she thinks with"/><TextBlock Style="{StaticResource Name}" Text="Who she thinks with (key needed)" VerticalAlignment="Center"/></DockPanel><TextBlock x:Name="ClaudeState" Style="{StaticResource State}" Margin="0,6,0,0"/>
          <TextBlock Style="{StaticResource Note}" Margin="0,10,0,0" Text="Your questions go there with your app names, sound outputs and current song."/>
          <TextBlock x:Name="BrainNote" Style="{StaticResource Note}" Margin="0,10,0,0"/>
          <PasswordBox x:Name="ClaudeKey" AutomationProperties.Name="Key for who she thinks with" Margin="0,12,0,12"/><WrapPanel><Button x:Name="ClaudeSave" Content="Connect"/><Button x:Name="ClaudeGet" Content="Open their website"/><Button x:Name="ClaudeForget" Content="Remove the key"/></WrapPanel></StackPanel></Border>
        <Border Style="{StaticResource Box}"><StackPanel><TextBlock Style="{StaticResource Name}" Text="ElevenLabs key (optional)"/><TextBlock x:Name="CloudState" Style="{StaticResource State}" Margin="0,6,0,0"/>
          <TextBlock Style="{StaticResource Note}" Margin="0,10,0,0" Text="More natural voices, with a free monthly allowance. What Alice says out loud is then sent to ElevenLabs."/>
          <TextBlock Style="{StaticResource Note}" Margin="0,10,0,0" Text="Make a free account, create an API key and paste it here. It is stored encrypted on this PC and only sent to ElevenLabs."/>
          <PasswordBox x:Name="Key" AutomationProperties.Name="ElevenLabs key" Margin="0,12,0,12"/><WrapPanel><Button x:Name="Connect" Content="Connect"/><Button x:Name="GetKey" Content="Open the ElevenLabs website"/><Button x:Name="Forget" Content="Remove the key"/></WrapPanel></StackPanel></Border>
      </StackPanel>

      <StackPanel x:Name="InHearing" Visibility="Collapsed">
        <Border Style="{StaticResource Box}"><DockPanel><Button x:Name="OpenSound" DockPanel.Dock="Right" Content="Sound settings" Margin="16,0,0,0" VerticalAlignment="Center"/><StackPanel><TextBlock Style="{StaticResource Name}" Text="Microphone"/><TextBlock x:Name="Mic" Style="{StaticResource State}" Margin="0,4,0,0"/><TextBlock Style="{StaticResource Note}" Text="She listens to the default microphone in Windows. If that is the wrong one, change it under Input, then restart Alice."/></StackPanel></DockPanel></Border>
        <Border Style="{StaticResource Box}"><DockPanel><CheckBox x:Name="CloudEar" AutomationProperties.Name="Use ElevenLabs to understand me"/><StackPanel><TextBlock Style="{StaticResource Name}" Text="Use ElevenLabs to understand me (recommended)"/><TextBlock Style="{StaticResource Note}" Text="Your question after 'Hey Alice' is sent to ElevenLabs as a recording and comes back as text. So is anything said in the few seconds she listens after an answer. The ElevenLabs key under API keys must be allowed to use Speech to Text. If that fails, she uses Windows."/></StackPanel></DockPanel></Border>
        <Border Style="{StaticResource Box}"><StackPanel><DockPanel><CheckBox x:Name="Better" AutomationProperties.Name="Better Windows hearing as the backup"/><StackPanel><TextBlock Style="{StaticResource Name}" Text="Better Windows hearing as the backup"/><TextBlock x:Name="HearingState" Style="{StaticResource State}" Margin="0,4,0,0"/><TextBlock Style="{StaticResource Note}" Text="Needs 'Online speech recognition' in Windows. While it is on, what you say after 'Hey Alice' can go to Microsoft to be turned into text. Waiting for 'Hey Alice' itself always stays on this PC."/></StackPanel></DockPanel><Button x:Name="OpenSpeech" Content="Open the Windows speech setting" Margin="0,12,0,0"/></StackPanel></Border>
      </StackPanel>

      <StackPanel x:Name="InChats" Visibility="Collapsed">
        <Border Style="{StaticResource Box}"><DockPanel><CheckBox x:Name="Keep" AutomationProperties.Name="Keep chats on this PC"/><StackPanel><TextBlock Style="{StaticResource Name}" Text="Keep chats on this PC"/><TextBlock Style="{StaticResource Note}" Text="Alice remembers recent ones, and you can look back at them or carry on with them. Chats in the Claude app are separate."/></StackPanel></DockPanel></Border>
        <Border Style="{StaticResource Box}"><StackPanel><TextBlock Style="{StaticResource Name}" Text="Saved chats"/><TextBlock x:Name="ChatCount" Style="{StaticResource State}" Margin="0,4,0,12"/><WrapPanel><Button x:Name="See" Content="Open previous chats"/><Button x:Name="Clear" Content="Delete all of them"/></WrapPanel></StackPanel></Border>
      </StackPanel>

      <StackPanel x:Name="InPhone" Visibility="Collapsed">
        <Border Style="{StaticResource Box}"><StackPanel><TextBlock Style="{StaticResource Name}" Text="Alice on your Android phone"/><TextBlock x:Name="LinkState" Style="{StaticResource State}" Margin="0,4,0,0"/><TextBlock Style="{StaticResource Note}" Text="Talk to her over your home Wi-Fi. The app can do what you can ask her here, plus a few things on the phone. Everything between the phone and this PC is encrypted with your code."/></StackPanel></Border>
        <Border Style="{StaticResource Box}"><DockPanel><Button x:Name="LinkWall" DockPanel.Dock="Right" Content="Allow" Margin="16,0,0,0" VerticalAlignment="Center"/><StackPanel><TextBlock Style="{StaticResource Name}" Text="1. Let the phone reach this PC"/><TextBlock Style="{StaticResource Note}" Text="Windows asks for permission once. Only devices on your home network can connect."/></StackPanel></DockPanel></Border>
        <Border Style="{StaticResource Box}"><StackPanel><TextBlock Style="{StaticResource Name}" Text="2. Make a code and type it into the Alice app"/><TextBlock Style="{StaticResource Note}" Text="Do not share it: whoever has it on your Wi-Fi can use Alice on this PC. It disappears when you leave this page."/>
          <TextBlock x:Name="LinkCode" FontSize="32" FontFamily="Consolas" FontWeight="Bold" Margin="0,12,0,0" Visibility="Collapsed"/><WrapPanel Margin="0,12,0,0"><Button x:Name="LinkMake" Content="Make a code"/><Button x:Name="LinkForget" Content="Disconnect the phone"/></WrapPanel></StackPanel></Border>
      </StackPanel>

    </Grid></ScrollViewer>
  </Grid>
</Grid>
'@

$settingsFile = Join-Path $dataFolder 'settings.json'; $cloudKeyFile = Join-Path $keyFolder 'elevenlabs.key'
$linkKey = Join-Path $keyFolder 'phone.key'; $linkRules = 'Alice phone app'
$cloudApi = if ($Picture -and $env:ALICE_TEST_VOICES) { $env:ALICE_TEST_VOICES } else { 'https://api.elevenlabs.io' }
$set = @{}; $conf = @{ ready = $false; loading = $true; page = ''; tick = [datetime]::MinValue; time = [datetime]::MinValue }
function Show-Oops([string]$text) { [void][System.Windows.MessageBox]::Show($win, $text, 'Alice') }

# ---- Voices ----
function Add-Choice($box, [string]$text, [string]$tag) { $i = New-Object System.Windows.Controls.ComboBoxItem; $i.Content = $text; $i.Tag = $tag; [void]$box.Items.Add($i) }
function Select-Choice($box, [string]$tag) { foreach ($i in $box.Items) { if ($i.Tag -eq $tag) { $box.SelectedItem = $i; return $true } }; return $false }
# The chosen voice stays in the list even when ElevenLabs can't be asked right now, so the choice is not lost.
function Select-Voice([string]$tag) {
    if (Select-Choice $set.Voice $tag) { return }
    if ($tag -like 'el:*' -and [IO.File]::Exists($cloudKeyFile)) { Add-Choice $set.Voice 'Your ElevenLabs voice' $tag; [void](Select-Choice $set.Voice $tag) }
    elseif (-not (Select-Choice $set.Voice 'Hazel')) { $set.Voice.SelectedIndex = 0 }
}
# The ElevenLabs key is stored encrypted for this Windows account. The text to be spoken goes to ElevenLabs while one of its voices is chosen.
function Send-Cloud([string]$method, [string]$path, $body) {
    $key = try { (New-Object System.Net.NetworkCredential '', (ConvertTo-SecureString ([IO.File]::ReadAllText($cloudKeyFile).Trim()))).Password } catch { '' }
    $request = New-Object System.Net.Http.HttpRequestMessage ([System.Net.Http.HttpMethod]::new($method)), "$cloudApi$path"
    $request.Headers.Add('xi-api-key', $key)
    if ($body) { $request.Content = New-Object System.Net.Http.StringContent (($body | ConvertTo-Json -Depth 4), [Text.Encoding]::UTF8, 'application/json') }
    return , $conf.http.SendAsync($request)
}
# Turns the finished reply into a WAV, or throws the reason it failed.
function Get-CloudWave($task) {
    if ($task.Status -ne 'RanToCompletion') { throw 'ElevenLabs could not be reached.' }
    $data = $task.Result.Content.ReadAsByteArrayAsync().Result
    if (-not $task.Result.IsSuccessStatusCode) {
        if ([Text.Encoding]::UTF8.GetString($data) -match 'quota') { throw 'Your ElevenLabs allowance for this month is used up.' }
        if ([int]$task.Result.StatusCode -eq 401) { throw 'ElevenLabs did not accept the key.' }
        throw "ElevenLabs said no ($([int]$task.Result.StatusCode))."
    }
    $wave = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter $wave
    $w.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $w.Write([int](36 + $data.Length)); $w.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt ')); $w.Write([int]16)
    $w.Write([int16]1); $w.Write([int16]1); $w.Write([int]24000); $w.Write([int]48000); $w.Write([int16]2); $w.Write([int16]16)
    $w.Write([Text.Encoding]::ASCII.GetBytes('data')); $w.Write([int]$data.Length); $w.Write($data); $w.Flush(); $wave.Position = 0
    return , $wave
}
# Asks for the voices of the connected account. The answer is shown by Show-CloudVoices when it is there, so the page never waits.
function Start-CloudVoices {
    $conf.voices = $null; $has = [IO.File]::Exists($cloudKeyFile); $set.Forget.IsEnabled = $has
    if ($has) { $set.CloudState.Text = 'Connecting...'; $conf.voices = Send-Cloud 'GET' '/v2/voices?page_size=100&voice_type=default' }
    else { $set.CloudState.Text = 'Not connected.'; Set-CloudVoices @() }
}
function Set-CloudVoices($list) {
    $was = $conf.loading; $conf.loading = $true
    try {
        $chosen = if ($set.Voice.SelectedItem) { $set.Voice.SelectedItem.Tag }
        foreach ($i in @($set.Voice.Items)) { if ($i.Tag -like 'el:*') { $set.Voice.Items.Remove($i) } }
        foreach ($v in ($list | Sort-Object name)) { Add-Choice $set.Voice "$($v.name) ($((@($v.labels.gender, $v.labels.accent) | Where-Object { $_ }) -join ', ')) - ElevenLabs" "el:$($v.voice_id)" }
        if ($chosen) { Select-Voice $chosen }
    } finally { $conf.loading = $was }
}
function Show-CloudVoices {
    $task = $conf.voices; if (-not $task -or -not $task.IsCompleted) { return }
    $conf.voices = $null
    if ($task.Status -ne 'RanToCompletion') { $set.CloudState.Text = 'ElevenLabs could not be reached.' }
    elseif (-not $task.Result.IsSuccessStatusCode) { $set.CloudState.Text = if ([int]$task.Result.StatusCode -in 401, 403) { 'ElevenLabs did not accept that key. It needs permission for Text to Speech, Speech to Text and reading Voices.' } else { "ElevenLabs said no ($([int]$task.Result.StatusCode))." } }
    else {
        $list = @(([Text.Encoding]::UTF8.GetString($task.Result.Content.ReadAsByteArrayAsync().Result) | ConvertFrom-Json).voices)
        Set-CloudVoices $list; $set.CloudState.Text = "Connected. $($list.Count) voices were added to the list under Voice."
        $set.TryState.Text = "$($set.Voice.Items.Count) voices to choose from."
    }
}
function Start-Try {
    try {
        if ($conf.player) { $conf.player.Stop() }; $conf.classic.SpeakAsyncCancelAll()
        $who = $set.CallMe.Text.Trim(); $tag = $set.Voice.SelectedItem.Tag
        $text = if ($set.Style.SelectedItem.Tag -eq 'butler') { "Good evening$(if ($who) { ", $who" }). All systems are ready. How may I be of assistance?" } else { "Hi$(if ($who) { " $who" }), I'm Alice. This is how I sound." }
        $v = $conf.list[$tag]
        if ($tag -like 'el:*') {
            $speed = [math]::Min(1.2, [math]::Max(0.7, $set.Rate.Value)); $set.Try.IsEnabled = $false
            $conf.try = Send-Cloud 'POST' "/v1/text-to-speech/$($tag.Substring(3))?output_format=pcm_24000" @{ text = $text; model_id = 'eleven_v4_turbo'; voice_settings = @{ speed = $speed } }
        } elseif ($v.modern) {
            $conf.modern.Voice = $v.modern; $conf.modern.Options.SpeakingRate = $set.Rate.Value; $conf.modern.Options.AudioPitch = $set.Pitch.Value
            $task = $asTask.MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream]).Invoke($null, @($conf.modern.SynthesizeTextToStreamAsync($text)))
            if (-not $task.Wait(5000)) { throw 'The voice took too long.' }
            $wav = New-Object System.IO.MemoryStream; [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($task.Result).CopyTo($wav); $wav.Position = 0
            $conf.player = New-Object System.Media.SoundPlayer $wav; $conf.player.Play()
        } else { $conf.classic.SelectVoice($v.classic); $conf.classic.Rate = [int](($set.Rate.Value - 1) * 10); [void]$conf.classic.SpeakAsync($text) }
    } catch { $set.Try.IsEnabled = $true; Show-Oops "That voice didn't work: $($_.Exception.Message)" }
}

# ---- Who she thinks with, and the key for it ----
$brainFile = Join-Path $dataFolder 'brain.txt'
$brains = [ordered]@{
    claude = @{ name = 'Claude'; site = 'https://platform.claude.com/settings/keys'; note = 'You pay Anthropic for what you use. Create a key on their website, with a little credit and a spending limit, then paste it here. It is stored encrypted on this PC and only sent to Anthropic.' }
    gemini = @{ name = 'Gemini'; site = 'https://aistudio.google.com/apikey'; note = 'Create a key on Google''s website and paste it here. It is stored encrypted on this PC and only sent to Google. Google''s terms ask you to be 18 or older, and it may use what you ask on the free plan. She can''t look things up online with Gemini.' }
    gpt    = @{ name = 'GPT'; site = 'https://platform.openai.com/settings/organization/api-keys'; note = 'You pay OpenAI for what you use. Create a key on their website, with a little credit and a spending limit, then paste it here. It is stored encrypted on this PC and only sent to OpenAI.' }
}
function Get-Brain { try { $b = [IO.File]::ReadAllText($brainFile).Trim(); if ($brains.Contains($b)) { return $b } } catch { }; return 'claude' }
function Get-BrainKey { return (Join-Path $keyFolder "$(Get-Brain).key") }
function Start-ClaudeCheck {
    $b = $brains[(Get-Brain)]; $set.BrainNote.Text = $b.note; $set.ClaudeGet.Content = "Open the $($b.name) website"
    $conf.check = $null; $has = [IO.File]::Exists((Get-BrainKey)); $set.ClaudeForget.IsEnabled = $has
    if (-not $has) { $set.ClaudeState.Text = "No $($b.name) key yet. Alice needs one to answer you."; return }
    $set.ClaudeState.Text = 'Checking your key...'
    $info = New-Object System.Diagnostics.ProcessStartInfo "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe", "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot 'Ask-AI.ps1')`" -Check"
    $info.UseShellExecute = $false; $info.CreateNoWindow = $true; $info.RedirectStandardError = $true; $info.StandardErrorEncoding = [Text.Encoding]::UTF8
    $conf.check = [System.Diagnostics.Process]::Start($info); $conf.checkText = $conf.check.StandardError.ReadToEndAsync()
}
function Show-ClaudeCheck {
    if (-not $conf.check -or -not $conf.check.HasExited -or -not $conf.checkText.IsCompleted) { return }
    $set.ClaudeState.Text = if ($conf.check.ExitCode -eq 0) { "Connected. Your $($brains[(Get-Brain)].name) key works." } else { $conf.checkText.Result.Trim() }; $conf.check = $null
}

# ---- The phone ----
function Get-Now([string]$what) { try { return ([IO.File]::ReadAllText($statusFile) | ConvertFrom-Json).$what } catch { } }
# Reading the rules straight from where Windows keeps them is quick; asking for them takes seconds.
function Test-Wall { try { $k = Get-Item 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules'; foreach ($n in $k.GetValueNames()) { if (([string]$k.GetValue($n)).Contains("|Name=$linkRules|")) { return $true } } } catch { }; return $false }
function Show-Link {
    $has = [IO.File]::Exists($linkKey); $set.LinkForget.IsEnabled = $has; $set.LinkMake.IsEnabled = $conf.wall; $set.LinkMake.Content = if ($has) { 'Make a new code' } else { 'Make a code' }
    $set.LinkWall.Content = if ($conf.wall) { 'Allowed' } else { 'Allow' }; $set.LinkWall.IsEnabled = -not $conf.wall
    $set.LinkState.Text = if (-not $conf.wall) { 'The Wi-Fi connection is not allowed yet (step 1).' } elseif (-not $has) { 'No phone connected.' } elseif (-not $S.running) { 'Alice is not running. Start her first.' } else { "Now: $(Get-Now 'phone')" }
}
function Show-Code([string]$code) { $set.LinkCode.Text = $code; $set.LinkCode.Visibility = if ($code) { 'Visible' } else { 'Collapsed' } }
# 12 characters that are hard to mix up, picked by Windows' own secure random numbers.
function New-LinkCode {
    $letters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; $dice = New-Object System.Security.Cryptography.RNGCryptoServiceProvider; $one = New-Object byte[] 1; $code = ''
    while ($code.Length -lt 12) { $dice.GetBytes($one); if ($one[0] -lt 248) { $code += $letters[$one[0] % 31] } }
    $dice.Dispose(); return $code
}

# ---- Load and save ----
function Show-Labels { $set.RateLabel.Text = "Speed  $([math]::Round($set.Rate.Value * 100))%"; $set.PitchLabel.Text = "Pitch  $([math]::Round($set.Pitch.Value * 100))%" }
function Save-Settings {
    Show-Labels; if ($conf.loading) { return }
    $now = [ordered]@{ voice = $set.Voice.SelectedItem.Tag; rate = [math]::Round($set.Rate.Value, 2); pitch = [math]::Round($set.Pitch.Value, 2); style = $set.Style.SelectedItem.Tag
        callMe = $set.CallMe.Text.Trim(); better = [bool]$set.Better.IsChecked; cloudHearing = [bool]$set.CloudEar.IsChecked; keepChats = [bool]$set.Keep.IsChecked }
    [IO.File]::WriteAllText($settingsFile, ($now | ConvertTo-Json)); $conf.time = [IO.File]::GetLastWriteTimeUtc($settingsFile)
}
function Read-Settings {
    $conf.time = [IO.File]::GetLastWriteTimeUtc($settingsFile)
    $now = @{ voice = 'Hazel'; rate = 1.0; pitch = 1.0; style = 'claude'; callMe = ''; better = $true; cloudHearing = $true; keepChats = $false }
    if ([IO.File]::Exists($settingsFile)) { try { $saved = [IO.File]::ReadAllText($settingsFile) | ConvertFrom-Json } catch { $conf.time = [datetime]::MinValue; return }; foreach ($k in @($now.Keys)) { if ($null -ne $saved.$k) { $now[$k] = $saved.$k } } }   # half-written: read again in a second
    $conf.loading = $true
    try {
        Select-Voice $now.voice; if (-not (Select-Choice $set.Style $now.style)) { $set.Style.SelectedIndex = 0 }
        $set.Rate.Value = $now.rate; $set.Pitch.Value = $now.pitch; $set.CallMe.Text = $now.callMe; $set.Better.IsChecked = [bool]$now.better; $set.CloudEar.IsChecked = [bool]$now.cloudHearing; $set.Keep.IsChecked = [bool]$now.keepChats
        Show-Labels
    } finally { $conf.loading = $false }
}
function Show-Hearing {
    $on = (Get-ItemProperty 'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' -ErrorAction SilentlyContinue).HasAccepted -eq 1
    $set.HearingState.Text = if ($on -and $set.Better.IsChecked) { 'On.' } elseif ($on) { 'Off here, allowed in Windows.' } else { 'Off: the Windows setting is off.' }
}
function Show-Count { $n = @(Get-Chats).Count; $set.ChatCount.Text = if ($n) { "$n chat$(if ($n -ne 1) { 's' }) saved on this PC." } else { 'No saved chats.' }; $set.Clear.IsEnabled = $set.See.IsEnabled = [bool]$n }

# ---- The page ----
function Show-SettingsPage([string]$name) {
    if ($name -ne 'Phone') { Show-Code '' }
    $conf.page = $name; foreach ($n in 'Voice', 'Keys', 'Hearing', 'Chats', 'Phone') { $set["In$n"].Visibility = if ($n -eq $name) { 'Visible' } else { 'Collapsed' } }
    $set.Scroll.ScrollToTop(); $conf.tick = [datetime]::MinValue
    if ($name -eq 'Chats') { Show-Count }; if ($name -eq 'Keys') { Start-ClaudeCheck }; if ($name -eq 'Phone') { $conf.wall = Test-Wall }
}
# Called by the dashboard's clock while the page is open.
function Update-Settings {
    if (-not $conf.ready -or $set.Page.Visibility -ne 'Visible') { return }
    Show-CloudVoices; Show-ClaudeCheck
    if ($conf.try -and $conf.try.IsCompleted) {
        $task = $conf.try; $conf.try = $null; $set.Try.IsEnabled = $true
        try { $conf.player = New-Object System.Media.SoundPlayer (Get-CloudWave $task); $conf.player.Play() } catch { Show-Oops "That voice didn't work: $($_.Exception.Message)" }
    }
    if ($conf.mic -and $conf.mic.IsCompleted) { $set.Mic.Text = if ($conf.mic.Status -eq 'RanToCompletion') { "Listening to: $($conf.mic.Result.Name)" } else { 'No microphone found.' }; $conf.mic = $null }
    if (((Get-Date) - $conf.tick).TotalSeconds -lt 1) { return }
    $conf.tick = Get-Date; if ([IO.File]::GetLastWriteTimeUtc($settingsFile) -ne $conf.time) { Read-Settings }   # also changed from the icon near the clock
    switch ($conf.page) { 'Hearing' { Show-Hearing } 'Phone' { Show-Link } }
}
function Open-Settings([string]$name) {
    if (-not $conf.ready) { Initialize-Settings }
    if ($name -notin 'Voice', 'Keys', 'Hearing', 'Chats', 'Phone') { $name = 'Voice' }
    Read-Settings; Start-CloudVoices
    try { $conf.mic = $asTask.MakeGenericMethod([Windows.Devices.Enumeration.DeviceInformation]).Invoke($null, @([Windows.Devices.Enumeration.DeviceInformation]::CreateFromIdAsync([Windows.Media.Devices.MediaDevice]::GetDefaultAudioCaptureId([Windows.Media.Devices.AudioDeviceRole]::Default)))) } catch { $set.Mic.Text = 'No microphone found.' }
    $set.Page.Visibility = 'Visible'; $set["Go$name"].IsChecked = $true; Show-SettingsPage $name; [void]$set["Go$name"].Focus()
}
function Close-Settings { Show-Code ''; $set.Key.Clear(); $set.ClaudeKey.Clear(); if ($conf.player) { $conf.player.Stop() }; $conf.classic.SpeakAsyncCancelAll(); $set.Page.Visibility = 'Collapsed'; [void]$ui.Settings.Focus() }
function Test-SettingsOpen { return $conf.ready -and $set.Page.Visibility -eq 'Visible' }

# Done once, the first time the page is opened.
function Initialize-Settings {
    Add-Type -AssemblyName System.Speech, System.Net.Http
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    foreach ($type in '[Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]', '[Windows.Media.SpeechSynthesis.SpeechSynthesisStream, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]', '[Windows.Media.Devices.MediaDevice, Windows.Media.Devices, ContentType = WindowsRuntime]', '[Windows.Devices.Enumeration.DeviceInformation, Windows.Devices.Enumeration, ContentType = WindowsRuntime]') { [void](& ([scriptblock]::Create($type))) }
    $page = [System.Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$settingsXaml)))
    foreach ($m in [regex]::Matches($settingsXaml, 'x:Name="(\w{2,})"')) { $e = $page.FindName($m.Groups[1].Value); if ($e) { $set[$m.Groups[1].Value] = $e } }
    $set.Page = $page; [System.Windows.Controls.Grid]::SetRowSpan($page, 2); [System.Windows.Controls.Grid]::SetColumnSpan($page, 3); [void]$win.Content.Children.Add($page)

    $conf.http = New-Object System.Net.Http.HttpClient; $conf.http.Timeout = [TimeSpan]::FromSeconds(10)
    $conf.modern = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer; $conf.classic = New-Object System.Speech.Synthesis.SpeechSynthesizer; $conf.list = [ordered]@{}
    foreach ($v in [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices) { $conf.list[($v.DisplayName -replace '^Microsoft ', '')] = @{ modern = $v; about = "$($v.Gender)".ToLower() + ", $($v.Language)" } }
    foreach ($v in $conf.classic.GetInstalledVoices()) {
        $short = $v.VoiceInfo.Name -replace '^Microsoft ', '' -replace ' Desktop$', ''
        if (-not $conf.list.Contains($short)) { $conf.list[$short] = @{ classic = $v.VoiceInfo.Name; about = "$($v.VoiceInfo.Gender)".ToLower() + ", $($v.VoiceInfo.Culture)" } }
    }
    foreach ($name in $conf.list.Keys) { Add-Choice $set.Voice "$name ($($conf.list[$name].about))" $name }
    Add-Choice $set.Style 'Friendly' 'claude'; Add-Choice $set.Style 'British butler: calm, polite, dry humour' 'butler'

    foreach ($n in 'Voice', 'Keys', 'Hearing', 'Chats', 'Phone') { $set["Go$n"].add_Checked({ Show-SettingsPage ($this.Name.Substring(2)) }) }
    $set.Back.add_Click({ Close-Settings })
    $set.Voice.add_SelectionChanged({ Save-Settings }); $set.Style.add_SelectionChanged({ Save-Settings }); $set.Rate.add_ValueChanged({ Save-Settings }); $set.Pitch.add_ValueChanged({ Save-Settings }); $set.CallMe.add_TextChanged({ Save-Settings })
    $set.Better.add_Click({ Save-Settings; Show-Hearing }); $set.CloudEar.add_Click({ Save-Settings }); $set.Keep.add_Click({ Save-Settings }); $set.Try.add_Click({ Start-Try })
    $set.PickClaude.add_Click({ [void](Select-Choice $set.Voice 'Hazel'); [void](Select-Choice $set.Style 'claude'); $set.Rate.Value = 1.0; $set.Pitch.Value = 1.0 })
    $set.PickButler.add_Click({ [void](Select-Choice $set.Voice 'George'); [void](Select-Choice $set.Style 'butler'); $set.Rate.Value = 1.1; $set.Pitch.Value = 0.85 })
    $set.OpenSpeech.add_Click({ Start-Process 'ms-settings:privacy-speech' }); $set.OpenSound.add_Click({ Start-Process 'ms-settings:sound' })
    $set.See.add_Click({ Close-Settings; Open-Chats })
    $set.Clear.add_Click({ if ([System.Windows.MessageBox]::Show($win, 'Delete all chats saved on this PC? This cannot be undone.', 'Alice', 'YesNo', 'Warning') -eq 'Yes') { [IO.File]::Delete($chatFile); Show-Count } })
    foreach ($b in $brains.Keys) { Add-Choice $set.Brain $brains[$b].name $b }; [void](Select-Choice $set.Brain (Get-Brain))
    $set.Brain.add_SelectionChanged({ $set.ClaudeKey.Clear(); [IO.File]::WriteAllText($brainFile, $set.Brain.SelectedItem.Tag); Start-ClaudeCheck })
    $set.ClaudeGet.add_Click({ Start-Process $brains[(Get-Brain)].site })
    $set.ClaudeSave.add_Click({ $key = $set.ClaudeKey.Password.Trim(); $set.ClaudeKey.Clear(); if ($key) { [IO.File]::WriteAllText((Get-BrainKey), (ConvertFrom-SecureString (ConvertTo-SecureString $key -AsPlainText -Force))); $key = $null; Start-ClaudeCheck } })
    $set.ClaudeForget.add_Click({ [IO.File]::Delete((Get-BrainKey)); Start-ClaudeCheck })
    $set.GetKey.add_Click({ Start-Process 'https://elevenlabs.io/app/developers/api-keys' })
    $set.Connect.add_Click({ $key = $set.Key.Password.Trim(); $set.Key.Clear(); if ($key) { [IO.File]::WriteAllText($cloudKeyFile, (ConvertFrom-SecureString (ConvertTo-SecureString $key -AsPlainText -Force))); Start-CloudVoices } })
    $set.Forget.add_Click({ [IO.File]::Delete($cloudKeyFile); Start-CloudVoices; Save-Settings })
    # Lets only the home network reach only this program on this port. Windows asks the user, because it changes the firewall.
    $set.LinkWall.add_Click({
        $node = (Join-Path $root 'Phone app\node.exe').Replace("'", "''")
        $work = "Remove-NetFirewallRule -DisplayName '$linkRules' -ErrorAction SilentlyContinue; Get-NetFirewallApplicationFilter -Program '$node' -ErrorAction SilentlyContinue | Get-NetFirewallRule | Where-Object { `$_.Direction -eq 'Inbound' -and `$_.Action -eq 'Block' } | Remove-NetFirewallRule; foreach (`$p in 'TCP', 'UDP') { New-NetFirewallRule -DisplayName '$linkRules' -Direction Inbound -Action Allow -Program '$node' -Protocol `$p -LocalPort 47821 -RemoteAddress LocalSubnet -Profile Any }"
        try { Start-Process powershell.exe "-NoProfile -WindowStyle Hidden -EncodedCommand $([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($work)))" -Verb RunAs -WindowStyle Hidden -Wait } catch { }
        $conf.wall = Test-Wall; Show-Link
    })
    $set.LinkMake.add_Click({
        if ([IO.File]::Exists($linkKey) -and [System.Windows.MessageBox]::Show($win, 'A new code disconnects the phone that is connected now. Continue?', 'Alice', 'YesNo', 'Question') -ne 'Yes') { return }
        $code = New-LinkCode; [IO.File]::WriteAllText($linkKey, (ConvertFrom-SecureString (ConvertTo-SecureString $code -AsPlainText -Force)))
        Show-Code $code.Insert(8, '-').Insert(4, '-'); Show-Link
    })
    $set.LinkForget.add_Click({ if ([System.Windows.MessageBox]::Show($win, 'Disconnect your phone? It needs a new code to connect again.', 'Alice', 'YesNo', 'Question') -eq 'Yes') { [IO.File]::Delete($linkKey); Show-Code ''; Show-Link } })
    $conf.ready = $true
}
