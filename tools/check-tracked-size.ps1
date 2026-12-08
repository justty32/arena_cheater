# Checks index blobs and the current files for every tracked path.
$ErrorActionPreference = 'Stop'
$limit = 1000000
$root = Split-Path -Parent $PSScriptRoot

function Get-GitIndexRecords {
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = 'git'
    $start.Arguments = 'ls-files --stage -z'
    $start.WorkingDirectory = $root
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.StandardOutputEncoding = [Text.Encoding]::UTF8
    $process = [Diagnostics.Process]::Start($start)
    try {
        $output = $process.StandardOutput.ReadToEnd()
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) { throw 'git ls-files failed' }
        return $output.Split([char]0, [StringSplitOptions]::RemoveEmptyEntries)
    } finally {
        $process.Dispose()
    }
}

Push-Location -LiteralPath $root
try {
    $records = @(Get-GitIndexRecords)
    $blobs = @{}
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $oversized = $false

    foreach ($record in $records) {
        if ($record -cnotmatch '(?s)^(\d{6}) ([0-9a-f]+) ([0-3])\t(.+)$') {
            throw 'Unexpected git ls-files record'
        }
        $mode, $hash, $stage, $path = $Matches[1], $Matches[2], $Matches[3], $Matches[4]
        if ($mode -ne '160000' -and $hash -notmatch '^0+$') {
            if (-not $blobs.ContainsKey($hash)) { $blobs[$hash] = [Collections.Generic.List[object]]::new() }
            $blobs[$hash].Add(@{ Path = $path; Stage = $stage })
        }
        if (-not $seen.Add($path)) { continue }

        $file = Get-Item -LiteralPath (Join-Path $root $path) -Force -ErrorAction SilentlyContinue
        if ($null -eq $file) { continue }
        if ($file.LinkType -eq 'SymbolicLink') {
            $size = [Text.Encoding]::UTF8.GetByteCount([string]$file.Target)
        } elseif ($file -is [IO.FileInfo]) {
            $size = $file.Length
        } else {
            continue
        }
        if ($size -gt $limit) {
            [Console]::Error.WriteLine("worktree ${size} bytes $path")
            $oversized = $true
        }
    }

    if ($blobs.Count -gt 0) {
        $previousEncoding = $OutputEncoding
        try {
            $OutputEncoding = [Text.UTF8Encoding]::new($false)
            $sizes = @($blobs.Keys | git cat-file '--batch-check=%(objectname) %(objecttype) %(objectsize)')
            $gitExit = $LASTEXITCODE
        } finally {
            $OutputEncoding = $previousEncoding
        }
        if ($gitExit -ne 0 -or $sizes.Count -ne $blobs.Count) { throw 'git cat-file batch failed' }
        foreach ($result in $sizes) {
            if ($result -cnotmatch '^([0-9a-f]+) blob ([0-9]+)$') { throw "Cannot read index blob: $result" }
            $size = [long]$Matches[2]
            if ($size -le $limit) { continue }
            foreach ($entry in $blobs[$Matches[1]]) {
                [Console]::Error.WriteLine("index stage $($entry.Stage) ${size} bytes $($entry.Path)")
                $oversized = $true
            }
        }
    }
    if ($oversized) { exit 1 }
    Write-Output "Tracked worktree files and index blobs are within $limit bytes."
    exit 0
} catch {
    [Console]::Error.WriteLine($_)
    exit 1
} finally {
    Pop-Location
}
