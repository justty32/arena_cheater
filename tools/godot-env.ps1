#requires -Version 7.2

# Dot-source this file to expose Invoke-GodotHeadless. Main owns the test schedule.
function Invoke-GodotHeadless {
    [CmdletBinding()]
    param(
        [string[]]$GodotArguments = @(),
        [string]$ProjectPath = '',
        [ValidateRange(1, 86400)]
        [int]$TimeoutSeconds = 120
    )

    $repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
    $project = $repo
    if ($ProjectPath) {
        $project = (Resolve-Path -LiteralPath $ProjectPath -ErrorAction Stop).Path
        if ($project -ne $repo -and -not $project.StartsWith($repo + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Headless project paths must remain inside this repository.'
        }
    }
    $exe = Join-Path $repo 'Godot_v4.7.2-stable_win64_console.exe'
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw "Godot console executable missing: $exe"
    }
    foreach ($argument in $GodotArguments) {
        if ($argument -eq '--') { break }
        if ($argument -match '^((--path|--log-file|--display-driver|--rendering-driver|--audio-driver)(=|$)|--project-manager$)') {
            throw "This argument is managed by Invoke-GodotHeadless: $argument"
        }
    }

    $tools = Join-Path $repo '.tools'
    [void][IO.Directory]::CreateDirectory($tools)
    try {
        $lock = [IO.File]::Open((Join-Path $tools 'godot-headless.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    } catch [IO.IOException] {
        throw "Cannot acquire the Godot headless lock in $tools. $($_.Exception.Message)"
    }

    $process = $null
    $started = $false
    $outFile = $null
    $errFile = $null
    try {
        $run = Join-Path $tools ('godot-runs/' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($run)
        $stdout = Join-Path $run 'stdout.log'
        $stderr = Join-Path $run 'stderr.log'
        $engineLog = Join-Path $run 'godot.log'

        $info = [Diagnostics.ProcessStartInfo]::new($exe)
        $info.WorkingDirectory = $project
        $info.UseShellExecute = $false
        $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        $directories = @{
            APPDATA         = 'godot-user/roaming'
            LOCALAPPDATA    = 'godot-user/local'
            TEMP            = 'tmp'
            TMP             = 'tmp'
            TMPDIR          = 'tmp'
            XDG_DATA_HOME   = 'godot-user/data'
            XDG_CONFIG_HOME = 'godot-user/config'
            XDG_CACHE_HOME  = 'godot-user/cache'
        }
        foreach ($entry in $directories.GetEnumerator()) {
            $directory = Join-Path $tools $entry.Value
            [void][IO.Directory]::CreateDirectory($directory)
            $info.Environment[$entry.Key] = $directory
        }
        foreach ($argument in @('--headless', '--path', $project, '--log-file', $engineLog) + $GodotArguments) {
            $info.ArgumentList.Add($argument)
        }

        $outFile = [IO.File]::Create($stdout)
        $errFile = [IO.File]::Create($stderr)
        $process = [Diagnostics.Process]::new()
        $process.StartInfo = $info
        $timer = [Diagnostics.Stopwatch]::StartNew()
        $started = $process.Start()
        if (-not $started) { throw 'Could not start Godot.' }

        try {
            $available = $process.ProcessorAffinity.ToInt64()
            $limited = [long]0
            $count = 0
            for ($index = 0; $index -lt 64 -and $count -lt 4; $index++) {
                $bit = [long]1 -shl $index
                if ($available -band $bit) {
                    $limited = $limited -bor $bit
                    $count++
                }
            }
            if ($limited -eq 0) { throw 'Godot has no available CPU affinity mask.' }
            $process.ProcessorAffinity = [IntPtr]::new($limited)
        } catch {
            if (-not $process.HasExited) { throw }
        }

        $copyOut = $process.StandardOutput.BaseStream.CopyToAsync($outFile)
        $copyErr = $process.StandardError.BaseStream.CopyToAsync($errFile)
        $limitMs = $TimeoutSeconds * 1000
        $nextMemoryCheckMs = 0
        while (-not $process.WaitForExit(100)) {
            if ($timer.ElapsedMilliseconds -ge $limitMs) {
                throw "Godot exceeded the ${TimeoutSeconds}s timeout. Logs: $run"
            }
            if ($timer.ElapsedMilliseconds -lt $nextMemoryCheckMs) { continue }

            # The console launcher can run the engine in a child process.
            $snapshot = Get-CimInstance -ClassName Win32_Process -ErrorAction Stop `
                -Property ProcessId, ParentProcessId, WorkingSetSize, PrivatePageCount
            $byParent = $snapshot | Group-Object ParentProcessId -AsHashTable -AsString
            $tree = [Collections.Generic.Queue[object]]::new()
            $root = $snapshot | Where-Object ProcessId -eq $process.Id | Select-Object -First 1
            if ($root) { $tree.Enqueue($root) }

            $seen = [Collections.Generic.HashSet[uint32]]::new()
            $workingSet = [uint64]0
            $privateMemory = [uint64]0
            while ($tree.Count -gt 0) {
                $member = $tree.Dequeue()
                if (-not $seen.Add($member.ProcessId)) { continue }
                $workingSet += $member.WorkingSetSize
                $privateMemory += $member.PrivatePageCount
                foreach ($child in $byParent[[string]$member.ProcessId]) {
                    $tree.Enqueue($child)
                }
            }
            if ($workingSet -gt 2GB -or $privateMemory -gt 2GB) {
                throw "Godot process tree exceeded 2 GiB (WorkingSet: $workingSet bytes, PrivateMemory: $privateMemory bytes). Logs: $run"
            }
            $nextMemoryCheckMs = $timer.ElapsedMilliseconds + 500
        }
        $remainingMs = [int][Math]::Max(0, $limitMs - $timer.ElapsedMilliseconds)
        if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($copyOut, $copyErr), $remainingMs)) {
            throw "Godot output streams did not close before the timeout. Logs: $run"
        }
        $outFile.Dispose()
        $errFile.Dispose()

        foreach ($log in @($stdout, $stderr, $engineLog)) {
            if ((Test-Path -LiteralPath $log) -and
                (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:' -Quiet)) {
                throw "Godot reported an engine or script error. Log: $log"
            }
        }
        if ($process.ExitCode -ne 0) {
            throw "Godot exited with code $($process.ExitCode). Logs: $run"
        }
        [pscustomobject]@{ ExitCode = 0; LogDirectory = $run }
    } finally {
        try {
            if ($started -and -not $process.HasExited) {
                $process.Kill($true)
                [void]$process.WaitForExit(5000)
            }
        } finally {
            if ($process) { $process.Dispose() }
            if ($outFile) { $outFile.Dispose() }
            if ($errFile) { $errFile.Dispose() }
            $lock.Dispose()
        }
    }
}
