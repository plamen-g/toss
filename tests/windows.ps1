# Checks that toss.exe starts on a plain Windows PC: it needs nothing that isn't part of Windows, its
# window opens, and when it can't, it says why. The workflows run it on the build:
#   tests/windows.ps1 target/release/toss.exe
param([Parameter(Mandatory)] [string] $exe)
$ErrorActionPreference = 'Stop'
$exe = (Resolve-Path $exe).Path

# .cargo/config.toml builds Visual C++'s runtime in.
if ([Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($exe)) -match 'VCRUNTIME\w*\.dll') {
    throw "toss.exe needs $($Matches[0]), which many PCs don't have"
}

# Opens toss as a double-click does, with its folder at $folder, and waits for a window with this title.
function Expect-Window($title, $folder) {
    $env:TOSS_HOME = $folder
    $toss = Start-Process $exe -PassThru
    $null = $toss.Handle # or its exit code can't be read later
    try {
        foreach ($second in 1..60) {
            Start-Sleep 1
            $toss.Refresh()
            if ($toss.HasExited) { throw "toss quit with exit code $($toss.ExitCode) instead of showing '$title'" }
            if ($toss.MainWindowTitle -eq $title) { Write-Host "ok: '$title' showed after $second s"; return }
        }
        throw "after a minute toss shows '$($toss.MainWindowTitle)' instead of '$title'"
    } finally {
        if (!$toss.HasExited) { $toss.Kill() }
    }
}

Expect-Window 'toss' (Join-Path ([IO.Path]::GetTempPath()) "toss-window-test-$PID")
Expect-Window 'toss stopped' $exe # a file is where its folder should be
