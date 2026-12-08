#requires -Version 7.2

[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateSet('start', 'stop', 'status')]
    [string]$Action
)

$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$consoleExe = Join-Path $repo 'Godot_v4.7.2-stable_win64_console.exe'
$editorExe = Join-Path $repo 'Godot_v4.7.2-stable_win64.exe'
$tools = Join-Path $repo '.tools'
$stateDir = Join-Path $tools 'mcp'
$pidFile = Join-Path $stateDir 'process.json'
$serverArgs = '--headless --editor --path "{0}" --max-fps 20 -- --mcp-server --mcp-port=19080 --mcp-transport=http' -f $repo
$repoToken = '"{0}"' -f [regex]::Escape($repo)
if ($repo -notmatch '\s') {
    $repoToken = '(?:{0}|{1})' -f $repoToken, [regex]::Escape($repo)
}
$commandTail = '\s--headless\s+--editor\s+--path\s+' + $repoToken +
    '\s+--max-fps\s+20\s+--\s+--mcp-server\s+--mcp-port=19080\s+--mcp-transport=http\s*$'

function Test-McpCommand($ProcessInfo, [string]$Executable) {
    return ($ProcessInfo.ExecutablePath -eq $Executable -and
        $ProcessInfo.CommandLine -match $commandTail)
}

function Get-TrackedMcpProcess {
    if (-not (Test-Path -LiteralPath $pidFile -PathType Leaf)) { return }

    $state = Get-Content -Raw -LiteralPath $pidFile | ConvertFrom-Json
    $processId = [int]$state.processId
    $process = Get-Process -Id $processId -ErrorAction SilentlyContinue
    if (-not $process) { return }
    if ($process.StartTime.ToUniversalTime().Ticks -ne [long]$state.startedUtcTicks) {
        return
    }

    $details = Get-CimInstance -ClassName Win32_Process -Filter "ProcessId = $processId"
    if (-not $details) { return }
    if (-not (Test-McpCommand $details $consoleExe)) {
        throw "PID $processId does not match this repository's Godot MCP launch."
    }
    return $process
}

function Limit-McpAffinity([Diagnostics.Process]$Process) {
    $available = $Process.ProcessorAffinity.ToInt64()
    $mask = [long]0
    $count = 0
    for ($index = 0; $index -lt 64 -and $count -lt 4; $index++) {
        $bit = [long]1 -shl $index
        if ($available -band $bit) {
            $mask = $mask -bor $bit
            $count++
        }
    }
    if ($mask -eq 0) { throw "No usable CPU affinity for PID $($Process.Id)." }
    $Process.ProcessorAffinity = [IntPtr]::new($mask)
}

function Wait-McpInitialize([Diagnostics.Process]$Process) {
    $handler = [Net.Http.HttpClientHandler]::new()
    $handler.UseProxy = $false
    $handler.AllowAutoRedirect = $false
    $client = [Net.Http.HttpClient]::new($handler)
    $deadline = [Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds(45))
    try {
        $client.Timeout = [TimeSpan]::FromSeconds(2)
        $client.DefaultRequestHeaders.Accept.ParseAdd('application/json')
        $client.DefaultRequestHeaders.Accept.ParseAdd('text/event-stream')
        if ($env:GODOT_MCP_TOKEN) {
            $client.DefaultRequestHeaders.Authorization =
                [Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer', $env:GODOT_MCP_TOKEN)
        }
        $body = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"godot-mcp-helper","version":"1.0"}}}'
        while (-not $deadline.IsCancellationRequested) {
            if ($Process.HasExited) {
                throw "Godot exited before MCP was ready (code $($Process.ExitCode)). Logs: $logPrefix.*.log"
            }
            $content = [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json')
            $response = $null
            try {
                $response = $client.PostAsync('http://127.0.0.1:19080/mcp', $content, $deadline.Token).GetAwaiter().GetResult()
                if ($response.IsSuccessStatusCode) {
                    $reply = $response.Content.ReadAsStringAsync($deadline.Token).GetAwaiter().GetResult() |
                        ConvertFrom-Json
                    if ($reply.id -eq 1 -and $reply.result.protocolVersion -and $reply.result.serverInfo) {
                        return
                    }
                } elseif ([int]$response.StatusCode -in 401, 403) {
                    throw "MCP initialize returned $([int]$response.StatusCode). Check GODOT_MCP_TOKEN and the server settings."
                }
            } catch [Net.Http.HttpRequestException], [OperationCanceledException], [ArgumentException] {
                # The listener may still be starting, or may not yet return JSON.
            } finally {
                if ($response) { $response.Dispose() }
                $content.Dispose()
            }
            [void]$deadline.Token.WaitHandle.WaitOne(250)
        }
        throw "MCP initialize did not succeed within 45 seconds. Logs: $logPrefix.*.log"
    } finally {
        $client.Dispose()
        $deadline.Dispose()
    }
}

[void][IO.Directory]::CreateDirectory($stateDir)
try {
    $lock = [IO.File]::Open((Join-Path $stateDir 'helper.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
} catch [IO.IOException] {
    throw 'Another Godot MCP helper operation holds the lock.'
}

try {
    if ($Action -eq 'start') {
        foreach ($directoryName in @('.tools', 'node_modules', 'dist', 'playwright-report', 'test-results')) {
            $directory = Join-Path $repo $directoryName
            if (-not (Test-Path -LiteralPath $directory -PathType Container)) { continue }

            $ignoreFile = Join-Path $directory '.gdignore'
            if (-not (Test-Path -LiteralPath $ignoreFile)) {
                [IO.File]::Open($ignoreFile, 'OpenOrCreate', 'Write', 'None').Dispose()
            }
        }
    }

    $existing = Get-TrackedMcpProcess
    if ($existing) {
        if ($Action -eq 'stop') {
            $existing.Kill($true)
            if (-not $existing.WaitForExit(5000)) {
                throw "Godot MCP PID $($existing.Id) did not exit within 5 seconds."
            }
            Remove-Item -LiteralPath $pidFile
            Write-Output 'Godot MCP stopped.'
        } else {
            $workingSet = $existing.WorkingSet64
            $cpuSeconds = $existing.TotalProcessorTime.TotalSeconds
            $children = Get-CimInstance -ClassName Win32_Process -Filter "ParentProcessId = $($existing.Id)"
            foreach ($child in $children) {
                if (Test-McpCommand $child $editorExe) {
                    $editor = Get-Process -Id $child.ProcessId -ErrorAction SilentlyContinue
                    if ($editor) {
                        $workingSet += $editor.WorkingSet64
                        $cpuSeconds += $editor.TotalProcessorTime.TotalSeconds
                    }
                }
            }
            Write-Output ('Godot MCP running (PID {0}, port 19080). Working set {1:N1} MiB, cumulative CPU {2:N2} s.' -f
                $existing.Id, ($workingSet / 1MB), $cpuSeconds)
        }
        return
    }

    if ($Action -ne 'start') {
        Write-Output 'Godot MCP is not running according to its PID record.'
        return
    }

    if (-not (Test-Path -LiteralPath $consoleExe -PathType Leaf)) {
        throw "Godot console executable missing: $consoleExe"
    }
    $processes = Get-CimInstance -ClassName Win32_Process -Filter "Name = 'Godot_v4.7.2-stable_win64_console.exe' OR Name = 'Godot_v4.7.2-stable_win64.exe'"
    foreach ($candidate in $processes) {
        if ((Test-McpCommand $candidate $consoleExe) -or (Test-McpCommand $candidate $editorExe)) {
            throw "Godot MCP already exists without a matching PID record (PID $($candidate.ProcessId))."
        }
    }
    if ([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 19080) {
        throw 'TCP port 19080 already has a listener.'
    }

    $directories = @{
        APPDATA = 'godot-user/roaming'
        LOCALAPPDATA = 'godot-user/local'
        TEMP = 'tmp'
        TMP = 'tmp'
        TMPDIR = 'tmp'
        XDG_DATA_HOME = 'godot-user/data'
        XDG_CONFIG_HOME = 'godot-user/config'
        XDG_CACHE_HOME = 'godot-user/cache'
        XDG_STATE_HOME = 'godot-user/state'
        XDG_RUNTIME_DIR = 'godot-user/runtime'
    }
    $oldEnvironment = @{}
    $launched = $null
    try {
        foreach ($entry in $directories.GetEnumerator()) {
            $directory = Join-Path $tools $entry.Value
            [void][IO.Directory]::CreateDirectory($directory)
            $oldEnvironment[$entry.Key] = [Environment]::GetEnvironmentVariable($entry.Key, 'Process')
            [Environment]::SetEnvironmentVariable($entry.Key, $directory, 'Process')
        }
        $logPrefix = Join-Path $stateDir ([guid]::NewGuid().ToString('N'))
        $launched = Start-Process -FilePath $consoleExe -ArgumentList $serverArgs -WorkingDirectory $repo `
            -WindowStyle Hidden -RedirectStandardOutput "$logPrefix.stdout.log" `
            -RedirectStandardError "$logPrefix.stderr.log" -PassThru
    } finally {
        foreach ($entry in $oldEnvironment.GetEnumerator()) {
            [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
        }
    }

    try {
        Limit-McpAffinity $launched
        # The console wrapper may spawn the editor before its affinity is set.
        $children = Get-CimInstance -ClassName Win32_Process -Filter "ParentProcessId = $($launched.Id)"
        foreach ($child in $children) {
            if (Test-McpCommand $child $editorExe) {
                $editor = Get-Process -Id $child.ProcessId -ErrorAction SilentlyContinue
                if ($editor) { Limit-McpAffinity $editor }
            }
        }
        Wait-McpInitialize $launched
        @{
            processId = $launched.Id
            startedUtcTicks = [string]$launched.StartTime.ToUniversalTime().Ticks
            stdout = "$logPrefix.stdout.log"
            stderr = "$logPrefix.stderr.log"
        } | ConvertTo-Json | Set-Content -LiteralPath $pidFile -Encoding utf8
    } catch {
        if (-not $launched.HasExited) { $launched.Kill($true) }
        throw
    }
    Write-Output "Godot MCP started (PID $($launched.Id), port 19080). Logs: $logPrefix.*.log"
} finally {
    $lock.Dispose()
}
