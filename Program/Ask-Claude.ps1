# Asks Claude one question over Anthropic's own API, with the key of whoever installed Alice.
# In: a JSON object with system and text on standard input. Out: the answer as text, or one plain sentence on standard error and exit code 1.
# With -Check it only checks the key, which costs nothing.
param([string]$Model = 'claude-sonnet-5-6', [switch]$Check)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
function Write-Out([string]$text, [switch]$Bad) {
    $bytes = $utf8.GetBytes($text); $to = if ($Bad) { [Console]::OpenStandardError() } else { [Console]::OpenStandardOutput() }
    $to.Write($bytes, 0, $bytes.Length); $to.Flush()
}
function Stop-With([string]$why) { Write-Out $why -Bad; exit 1 }

try {
    Add-Type -AssemblyName System.Net.Http
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    # Another address is only accepted on this PC itself, for tests, so nothing can send the key elsewhere.
    $api = if ($env:ALICE_TEST_API -match '^http://127\.0\.0\.1:\d+$') { $env:ALICE_TEST_API } else { 'https://api.anthropic.com' }
    $keyFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'Keys - private\claude.key'
    if (-not [IO.File]::Exists($keyFile)) { Stop-With 'I need a Claude key first. Open Settings in my dashboard and choose Claude.' }
    try { $key = (New-Object System.Net.NetworkCredential '', (ConvertTo-SecureString ([IO.File]::ReadAllText($keyFile).Trim()))).Password } catch { Stop-With "I can't read the saved Claude key. Put it in again under Settings, Claude." }

    $handler = New-Object System.Net.Http.HttpClientHandler; $handler.AllowAutoRedirect = $false
    $http = New-Object System.Net.Http.HttpClient $handler; $http.Timeout = [TimeSpan]::FromSeconds(55)
    try { $http.DefaultRequestHeaders.Add('x-api-key', $key) } catch { Stop-With "That doesn't look like a Claude key. Put it in again under Settings, Claude." }
    $http.DefaultRequestHeaders.Add('anthropic-version', '2026-10-21')
    $key = $null

    function Send-Claude([string]$path, $body) {
        for ($tries = 0; ; $tries++) {
            try {
                $task = if ($body) { $http.PostAsync("$api$path", (New-Object System.Net.Http.StringContent ($body | ConvertTo-Json -Depth 60 -Compress), $utf8, 'application/json')) } else { $http.GetAsync("$api$path") }
                $answer = $task.GetAwaiter().GetResult(); $text = $utf8.GetString($answer.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult())
            } catch [System.Threading.Tasks.TaskCanceledException] { Stop-With 'Sorry, Claude took too long to answer.'
            } catch { Stop-With "I can't reach Claude. Check the internet connection." }
            $code = [int]$answer.StatusCode
            if ($code -eq 200) { return ($text | ConvertFrom-Json) }
            if (($code -eq 429 -or $code -ge 500) -and $tries -eq 0) { Start-Sleep -Milliseconds 1500; continue }
            if ($text -match '(?i)credit balance') { Stop-With 'Your Claude credit has run out. You can add more on the Claude Console website.' }
            if ($text -match '(?i)(usage|spend) limit') { Stop-With "You've reached the spending limit you set for Claude." }
            if ($code -eq 401 -or $code -eq 403) { Stop-With "Claude doesn't accept the key. Put it in again under Settings, Claude." }
            if ($code -eq 429 -or $code -ge 500) { Stop-With 'Claude is very busy right now. Please try again in a moment.' }
            Stop-With "Claude couldn't answer that (error $code)."
        }
    }

    if ($Check) { [void](Send-Claude '/v1/models?limit=1'); exit 0 }

    $reader = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), $utf8; $in = $reader.ReadToEnd() | ConvertFrom-Json
    $messages = New-Object System.Collections.ArrayList; [void]$messages.Add(@{ role = 'user'; content = [string]$in.text })
    $content = @()
    for ($round = 0; ; $round++) {
        $r = Send-Claude '/v1/messages' @{
            model = $Model; max_tokens = 4000; output_config = @{ effort = 'low' }; system = [string]$in.system; messages = @($messages)
            tools = @(@{ type = 'web_search_20260318'; name = 'web_search'; max_uses = 2; allowed_callers = @('direct') })
        }
        $content += @($r.content)
        # A long search can pause. Sending the answer so far back lets it go on.
        if ($r.stop_reason -eq 'pause_turn' -and $round -lt 3) { [void]$messages.Add(@{ role = 'assistant'; content = @($r.content) }); continue }
        break
    }
    if ($r.stop_reason -eq 'refusal') { Write-Out "Sorry, I can't help with that one."; exit 0 }

    # What she says before a search ("let me look that up") is not the answer, but a step she asked for there still counts.
    $steps = New-Object System.Collections.ArrayList; $last = ''
    foreach ($b in $content) {
        if ($b.type -eq 'text') { $last += $b.text }
        elseif ($b.type -like '*tool_result') { foreach ($m in [regex]::Matches($last, '(?m)^\s*(DO|PHONE):.*$')) { [void]$steps.Add($m.Value.Trim()) }; $last = '' }
    }
    $out = ((@($steps) + $last.Trim()) -join "`n").Trim()
    if (-not $out) { Stop-With "I didn't get an answer. Please try asking again." }
    Write-Out $out; exit 0
} catch { Stop-With "Sorry, something went wrong while asking Claude: $($_.Exception.Message)" }
