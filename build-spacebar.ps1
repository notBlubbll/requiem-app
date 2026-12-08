#Requires -Version 5.1
<#
  build-spacebar.ps1 - build Requiem for a Spacebar-compatible server.

  Why this is not just "cargo build":
  * FFmpeg 9 headers name CUarray / CUDA_ARRAY3D_DESCRIPTOR. The vendored
    ffmpeg-sys-next adds the missing typedefs (see vendor/ffmpeg-sys-next).
  * On machines with Panda Dome, lld-link.exe can create the final exe and
    have it silently disappear. Linking the bin with the stock MSVC link.exe
    avoids that. Cargo still uses lld-link for every other unit.
  * Cargo chooses the linker, so the script builds with Cargo first, then
    replays the recorded rustc link command for the bin with link.exe.

  Requirements:
  * Rust 1.99.0 (rust-toolchain.toml; rustup installs it automatically)
  * Visual Studio 2022 C++ build tools + Windows SDK (vcvars64.bat)
  * CMake and Ninja on PATH (BoringSSL / Skia)
  * FFmpeg 9.0.x shared build (Gyan) with include/, lib/ and bin/
  * vendor/ASIOSDK (run: cargo requiem asio, or unpack the Steinberg SDK)
#>
[CmdletBinding()]
param(
    [string]$FfmpegDir = $env:FFMPEG_DIR,
    [string]$TargetDir = (Join-Path $PSScriptRoot "target"),
    [string]$DistDir = (Join-Path $PSScriptRoot "dist")
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$targetDir = $TargetDir
$verbose = Join-Path $env:TEMP "requiem-build-spacebar-verbose.log"

function Find-VcVars {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vswhere) {
        $vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null
        if ($vs) {
            $candidate = Join-Path $vs "VC\Auxiliary\Build\vcvars64.bat"
            if (Test-Path $candidate) { return $candidate }
        }
    }
    foreach ($edition in "BuildTools", "Community", "Professional", "Enterprise") {
        $candidate = "C:\Program Files (x86)\Microsoft Visual Studio\2022\$edition\VC\Auxiliary\Build\vcvars64.bat"
        if (Test-Path $candidate) { return $candidate }
    }
    throw "vcvars64.bat not found. Install the Desktop development with C++ workload."
}

if (-not $FfmpegDir) { throw "Set FFMPEG_DIR to an FFmpeg 9.0.x shared build, or pass -FfmpegDir." }
if (-not (Test-Path (Join-Path $FfmpegDir "include\libavutil\avutil.h"))) { throw "FFMPEG_DIR has no include/libavutil: $FfmpegDir" }
if (-not (Test-Path (Join-Path $root "vendor\ASIOSDK\common\asio.h"))) { throw "vendor/ASIOSDK is missing. Run: cargo requiem asio" }

$vcvars = Find-VcVars
New-Item -ItemType Directory -Force $DistDir | Out-Null

# Make sure the bin is recompiled so its rustc command is in the verbose log.
(Get-Item (Join-Path $root "crates\requiem\src\main.rs")).LastWriteTime = Get-Date

# 1) Build the libraries and record rustc commands.
$buildBat = Join-Path $env:TEMP "requiem-build-spacebar-cargo.bat"
$buildBatContent = @"
@echo off
call "$vcvars" >nul
set "CARGO_TARGET_DIR=$targetDir"
set "CARGO_PROFILE_DEV_DEBUG=0"
set "CARGO_INCREMENTAL=0"
set "FFMPEG_DIR=$FfmpegDir"
set "RUSTC_WRAPPER="
cd /d "$root"
cargo build -p requiem -v > "$verbose" 2>&1
exit /b %ERRORLEVEL%
"@
Set-Content -Path $buildBat -Value $buildBatContent -Encoding ASCII

Write-Host "Building libraries..."
& cmd.exe /c $buildBat
if ($LASTEXITCODE -ne 0) { throw "cargo build failed; see $verbose" }

# 2) Replay the bin link with MSVC link.exe.
$log = Get-Content $verbose
$binLine = $null
for ($i = $log.Count - 1; $i -ge 0; $i--) {
    if ($log[$i] -match "crate-name requiem .*main\.rs") { $binLine = $log[$i]; break }
}
if (-not $binLine) { throw "No bin rustc command in $verbose" }

$start = $binLine.IndexOf("Running ") + 9
$cmd = $binLine.Substring($start).Trim().Trim([char]96).Trim()
$cmd = $cmd -replace "^sccache ", ""
$cmd = $cmd -replace "--out-dir \S+", "--out-dir `"$DistDir`""
$cmd = $cmd.Replace("-C linker=lld-link.exe", "-C linker=link.exe")
$cmd = $cmd.Replace("-C strip=debuginfo", "-C strip=none")

$linkBat = Join-Path $env:TEMP "requiem-build-spacebar-link.bat"
$linkBatContent = @"
@echo off
call "$vcvars" >nul
cd /d "$root"
$cmd
exit /b %ERRORLEVEL%
"@
Set-Content -Path $linkBat -Value $linkBatContent -Encoding ASCII

Write-Host "Linking with MSVC link.exe..."
& cmd.exe /c $linkBat
if ($LASTEXITCODE -ne 0) { throw "link failed" }

$exe = Join-Path $DistDir "requiem.exe"
if (-not (Test-Path $exe)) { throw "link reported success but $exe is missing" }

# 3) FFmpeg DLLs must sit next to the exe.
Get-ChildItem (Join-Path $targetDir "debug") -Filter *.dll -ErrorAction SilentlyContinue | ForEach-Object {
    $dll = $_
    try { Copy-Item $dll.FullName $DistDir -Force } catch { Write-Warning "could not copy $($dll.Name) (is Requiem running?)" }
}

$size = [math]::Round((Get-Item $exe).Length / 1MB, 1)
Write-Host "Built $exe ($size MB)"
Write-Host "Run it with: .\run-spacebar.bat"