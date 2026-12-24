# Tests the game and builds the Windows x64 version into build\.
#   .\build.ps1              tests, then builds
#   .\build.ps1 -SkipTests   only builds
param([switch]$SkipTests)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$game = Join-Path $root "game"
$godot = Join-Path $root "tools\godot\Godot_v4.8-stable_win64_console.exe"
$out = Join-Path $root "build\SyberAI-Tycoon"
$work = Join-Path ([IO.Path]::GetTempPath()) "aics-build-$PID"
if (-not (Test-Path $godot)) { throw "Godot 4.8 is missing: see README.md, 'Building'." }
New-Item -ItemType Directory -Force $work, $out | Out-Null
function Start-Godot([string]$name, [string]$arguments) {
  $p = Start-Process $godot "--path `"$game`" $arguments" -PassThru -NoNewWindow -RedirectStandardOutput "$work\$name.txt" -RedirectStandardError "$work\$name.err.txt"
  $null = $p.Handle # keeps the exit code readable
  $p
}
(Start-Godot "import" "--headless --import").WaitForExit()
if (-not $SkipTests) {
  $parts = "stages","market","books","oldsaves","newersaves","competitors","saves","start","words","autonomy","people","business","damage","levels","eras","years",
    "hardware","datasets","laboratory","design","training","costs","bench","versions","hosting","api","managers","nothing_real",
    "construction","placing","paying","seating","land","shells","buildsaves","floors","lifts",
    "centres","centre_work","technicians","centre_saves",
    "heat","cooling","electricity","sunlight","agreements","plants","ways","academy","handover",
    "late_game","offers","size_costs","many_models","wings","duties",
    "tenants","audits","failures","blackouts","landlords","network","releases","extremes","skies",
    "chips","people_tasks","exchange","startups","evenings","decisions","sounds",
    "race","talking","robots","yourself","everyday","faraway","treaties","politics","arena","plans","hints",
    "beyond","goodbyes","chatter","intruders","facades"
  # as many at a time as the processor has cores
  $most = [Math]::Max(2, [Math]::Min(12, [int]([Environment]::ProcessorCount / 2)))
  $jobs = @()
  $bad = 0
  foreach ($t in $parts) {
    while (@($jobs | Where-Object { -not $_.Process.HasExited }).Count -ge $most) { Start-Sleep -Milliseconds 100 }
    New-Item -ItemType Directory -Force "$work\$t" | Out-Null
    $jobs += [pscustomobject]@{ Name = $t; Process = (Start-Godot $t "--headless res://tests/run.tscn -- --part=$t `"--data-dir=$work\$t`"") }
  }
  foreach ($j in $jobs) {
    $j.Process.WaitForExit()
    $ok = $j.Process.ExitCode -eq 0
    if (-not $ok) { $bad++; Get-Content "$work\$($j.Name).txt" | Select-String "FAIL|ERROR" }
    "{0,-13} {1}" -f $j.Name, $(if ($ok) { "passed" } else { "FAILED" })
  }
  if ($bad) { throw "$bad test parts failed; nothing was built." }
}
$e = Start-Godot "export" "--headless --export-release `"Windows x64`" `"$out\SyberAI-Tycoon.exe`""
$e.WaitForExit()
if ($e.ExitCode -ne 0) { Get-Content "$work\export.err.txt"; throw "The export failed." }
(Start-Godot "notices" "--headless res://tests/notices.tscn -- `"--to=$out\THIRD_PARTY.txt`" `"--data-dir=$work`"").WaitForExit()
Copy-Item (Join-Path $root "docs\READ ME.txt") $out
Copy-Item (Join-Path $root "LICENSE.md") $out
# the built program checks itself: it plays, saves, loads and draws
New-Item -ItemType Directory -Force "$work\check" | Out-Null
$c = Start-Process "$out\SyberAI-Tycoon.exe" "-- --check `"--data-dir=$work\check`"" -PassThru
if (-not $c.WaitForExit(40000)) { $c.Kill(); throw "The built game didn't finish its self-check." }
$check = Get-Content "$work\check\check.txt"
$check
if ($check -match "different|missing|can't") { throw "The built game failed its self-check." }
Copy-Item "$work\check\check.png" (Join-Path $root "build\self-check.png")
$zip = Join-Path $root "build\SyberAI-Tycoon-Windows-x64.zip"
if (Test-Path $zip) { Remove-Item $zip }
# (Compress-Archive writes folder names with backslashes, which other unpackers dislike)
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::Open($zip, "Create")
try {
  foreach ($file in Get-ChildItem $out -File) {
    $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, "SyberAI-Tycoon/$($file.Name)", "Optimal")
  }
} finally { $archive.Dispose() }
"{0}  {1:N1} MB  SHA-256 {2}" -f (Split-Path $zip -Leaf), ((Get-Item $zip).Length / 1MB), (Get-FileHash $zip).Hash
Remove-Item -Recurse -Force $work
