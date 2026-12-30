# Asks one question to Claude, Gemini or GPT, over that company's own API, with the key of whoever installed Alice.
# Which one is in "Settings and chats\brain.txt": claude, gemini or gpt. Without that file it is Claude.
# In: a JSON object with system and text on standard input. Out: the answer as text, or one plain sentence on standard error and exit code 1.
# With -Check it only checks the key, which costs nothing. -Model picks another Claude model.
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
    $brains = @{
        claude = @{ name = 'Claude'; maker = 'Anthropic'; api = 'https://api.anthropic.com'; header = 'x-api-key'; before = ''; check = '/v1/models?limit=1' }
        gemini = @{ name = 'Gemini'; maker = 'Google'; api = 'https://generativelanguage.googleapis.com'; header = 'x-goog-api-key'; before = ''; check = '/v1beta/models?pageSize=1'; model = 'gemini-3.5-flash-lite' }
        gpt    = @{ name = 'GPT'; maker = 'OpenAI'; api = 'https://api.openai.com'; header = 'Authorization'; before = 'Bearer '; check = '/v1/models'; model = 'gpt-6.1-terra' }
    }
    $root = Split-Path $PSScriptRoot -Parent; $id = 'claude'
    try { $saved = [IO.File]::ReadAllText((Join-Path $root 'Settings and chats\brain.txt')).Trim(); if ($brains.ContainsKey($saved)) { $id = $saved } } catch { }
    $brain = $brains[$id]; $who = $brain.name
    # Another address is only accepted on this PC itself, for tests, so nothing can send the key elsewhere.
    $api = if ($env:ALICE_TEST_API -match '^http://127\.0\.0\.1:\d+$') { $env:ALICE_TEST_API } else { $brain.api }
    $keyFile = Join-Path $root "Keys - private\$id.key"
    if (-not [IO.File]::Exists($keyFile)) { Stop-With "I need a $who key first. Open Settings in my dashboard and choose API keys." }
    try { $key = (New-Object System.Net.NetworkCredential '', (ConvertTo-SecureString ([IO.File]::ReadAllText($keyFile).Trim()))).Password } catch { Stop-With "I can't read the saved $who key. Put it in again under Settings, API keys." }

    $handler = New-Object System.Net.Http.HttpClientHandler; $handler.AllowAutoRedirect = $false
    $http = New-Object System.Net.Http.HttpClient $handler; $http.Timeout = [TimeSpan]::FromSeconds(55)
    try { $http.DefaultRequestHeaders.Add($brain.header, "$($brain.before)$key") } catch { Stop-With "That doesn't look like a $who key. Put it in again under Settings, API keys." }
    if ($id -eq 'claude') { $http.DefaultRequestHeaders.Add('anthropic-version', '2026-10-21') }
    $key = $null

    function Send-Question([string]$path, $body) {
        for ($tries = 0; ; $tries++) {
            try {
                $task = if ($body) { $http.PostAsync("$api$path", (New-Object System.Net.Http.StringContent ($body | ConvertTo-Json -Depth 60 -Compress), $utf8, 'application/json')) } else { $http.GetAsync("$api$path") }
                $answer = $task.GetAwaiter().GetResult(); $text = $utf8.GetString($answer.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult())
            } catch [System.Threading.Tasks.TaskCanceledException] { Stop-With "Sorry, $who took too long to answer."
            } catch { Stop-With "I can't reach $who. Check the internet connection." }
            $code = [int]$answer.StatusCode
            if ($code -eq 200) { return ($text | ConvertFrom-Json) }
            if ($code -eq 402 -or $text -match '(?i)credit balance|insufficient_quota|credit_balance_exhausted') { Stop-With "Your $who credit has run out. You can add more on the $($brain.maker) website." }
            if ($text -match '(?i)(usage|spend) limit') { Stop-With "You've reached the spending limit you set for $who." }
            if ($code -in 401, 403 -or $text -match '(?i)API_KEY_INVALID|API key not valid') { Stop-With "$who doesn't accept the key. Put it in again under Settings, API keys." }
            if (($code -eq 429 -or $code -ge 500) -and $tries -eq 0) { Start-Sleep -Milliseconds 1500; continue }
            if ($code -eq 429 -and $id -eq 'gemini') { Stop-With "You've used up your Gemini allowance for now. Please try again later." }
            if ($code -eq 429 -or $code -ge 500) { Stop-With "$who is very busy right now. Please try again in a moment." }
            if ($text -match '(?i)location is not supported') { Stop-With "$who can't be used in your country with this key." }
            Stop-With "$who couldn't answer that (error $code)."
        }
    }

    if ($Check) { [void](Send-Question $brain.check); exit 0 }

    $reader = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), $utf8; $in = $reader.ReadToEnd() | ConvertFrom-Json
    $system = ([string]$in.system).Replace('{NAME}', $who).Replace('{MAKER}', $brain.maker); $question = [string]$in.text
    # Google wants its search suggestions shown next to every answer that used its search. Alice speaks her answers, so with Gemini she doesn't search by herself.
    $system = if ($id -eq 'gemini') { $system -replace '(?s)\{WEB\}.*?\{/WEB\}', 'You cannot look things up on the web yourself. For anything current, such as weather, news, scores or prices, say so and offer to open a search in the browser; do that with search_web when they ask.' } else { $system -replace '\{/?WEB\}', '' }
    if ($id -ne 'claude') { $question = $question -replace '(?m)^Claude: ', 'You: ' }   # how earlier answers are kept in the chats
    $no = "Sorry, I can't help with that one."

    if ($id -eq 'gemini') {
        $r = Send-Question "/v1beta/models/$($brain.model):generateContent" @{
            systemInstruction = @{ parts = @(@{ text = $system }) }; contents = @(@{ role = 'user'; parts = @(@{ text = $question }) })
            generationConfig = @{ maxOutputTokens = 4000; thinkingConfig = @{ thinkingLevel = 'LOW' } }
        }
        $first = @($r.candidates)[0]
        $out = (@($first.content.parts | Where-Object { $_.text -and -not $_.thought } | ForEach-Object { $_.text }) -join '').Trim()
        if (-not $out -and ($r.promptFeedback.blockReason -or $first.finishReason -in 'SAFETY', 'PROHIBITED_CONTENT', 'BLOCKLIST', 'SPII')) { $out = $no }
    } elseif ($id -eq 'gpt') {
        $r = Send-Question '/v1/responses' @{
            model = $brain.model; instructions = $system; input = $question; max_output_tokens = 4000; reasoning = @{ effort = 'low' }
            tools = @(@{ type = 'web_search' }); max_tool_calls = 2; store = $false
        }
        $parts = @($r.output | Where-Object { $_.type -eq 'message' } | ForEach-Object { $_.content })
        $out = (@($parts | Where-Object { $_.type -eq 'output_text' } | ForEach-Object { $_.text }) -join '').Trim()
        if (-not $out -and @($parts | Where-Object { $_.type -eq 'refusal' }).Count) { $out = $no }
        # Links can't be read aloud, so the sites an answer came from are named at the end instead.
        $sites = @($parts | ForEach-Object { $_.annotations } | Where-Object { $_.type -eq 'url_citation' } | ForEach-Object { try { ([uri]$_.url).Host -replace '^www\.', '' } catch { } } | Select-Object -Unique -First 2)
        if ($out -and $sites.Count) { $out = ($out -replace '\s*\(\s*\[[^\]]+\]\(https?://[^)]*\)(\s*[,;]\s*\[[^\]]+\]\(https?://[^)]*\))*\s*\)', '').Trim() + " Source: $($sites -join ' and ')." }
    } else {
        $messages = New-Object System.Collections.ArrayList; [void]$messages.Add(@{ role = 'user'; content = $question })
        $content = @()
        for ($round = 0; ; $round++) {
            $r = Send-Question '/v1/messages' @{
                model = $Model; max_tokens = 4000; output_config = @{ effort = 'low' }; system = $system; messages = @($messages)
                tools = @(@{ type = 'web_search_20260318'; name = 'web_search'; max_uses = 2; allowed_callers = @('direct') })
            }
            $content += @($r.content)
            # A long search can pause. Sending the answer so far back lets it go on.
            if ($r.stop_reason -eq 'pause_turn' -and $round -lt 3) { [void]$messages.Add(@{ role = 'assistant'; content = @($r.content) }); continue }
            break
        }
        if ($r.stop_reason -eq 'refusal') { Write-Out $no; exit 0 }

        # What she says before a search ("let me look that up") is not the answer, but a step she asked for there still counts.
        $steps = New-Object System.Collections.ArrayList; $last = ''
        foreach ($b in $content) {
            if ($b.type -eq 'text') { $last += $b.text }
            elseif ($b.type -like '*tool_result') { foreach ($m in [regex]::Matches($last, '(?m)^\s*(DO|PHONE):.*$')) { [void]$steps.Add($m.Value.Trim()) }; $last = '' }
        }
        $out = ((@($steps) + $last.Trim()) -join "`n").Trim()
    }
    if (-not $out) { Stop-With "I didn't get an answer. Please try asking again." }
    Write-Out $out; exit 0
} catch { Stop-With "Sorry, something went wrong while asking for an answer: $($_.Exception.Message)" }
