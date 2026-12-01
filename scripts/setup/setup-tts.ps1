# Local AI Studio - Kokoro TTS setup for Windows

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent (Split-Path -Parent $scriptDir)
$appDir = Join-Path $rootDir "app"
$toolsDir = Join-Path $appDir "tools"
$nodeDir = Join-Path $toolsDir "node-win"
$nodeExe = Join-Path $nodeDir "node.exe"
$npmCmd = Join-Path $nodeDir "npm.cmd"
$runtimeDir = Join-Path $appDir "tts-runtime"
$modelsDir = Join-Path $appDir "tts-models"
$outputsDir = Join-Path $appDir "tts-outputs"
$cacheDir = Join-Path $appDir "tts-cache"

function Print-OK { param([string]$m); Write-Host "   OK  $m" -ForegroundColor Green }
function Print-Info { param([string]$m); Write-Host "   >>  $m" -ForegroundColor Cyan }
function Print-Fail { param([string]$m); Write-Host "   XX  $m" -ForegroundColor Red }

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Cyan
Write-Host "   Setting up Kokoro ONNX Text-to-Speech runtime" -ForegroundColor Cyan
Write-Host "  ============================================================" -ForegroundColor Cyan
Write-Host ""

New-Item -ItemType Directory -Force -Path $runtimeDir, $modelsDir, $outputsDir, $cacheDir | Out-Null

if (-not (Test-Path $nodeExe) -or -not (Test-Path $npmCmd)) {
    Print-Fail "Portable Node.js is missing. Run scripts/setup/setup.ps1 first."
    exit 1
}

# Security hardening: install exact, reviewed versions from the committed lockfile
# (scripts\config\tts-runtime) instead of whatever is newest on npm.
$pinnedDir = Join-Path $rootDir "scripts\config\tts-runtime"
Copy-Item -Force (Join-Path $pinnedDir "package.json") (Join-Path $runtimeDir "package.json")
Copy-Item -Force (Join-Path $pinnedDir "package-lock.json") (Join-Path $runtimeDir "package-lock.json")

Push-Location $runtimeDir
$oldPath = $env:PATH
$oldOrtCuda = $env:ONNXRUNTIME_NODE_INSTALL_CUDA
try {
    $env:PATH = "$nodeDir;$env:PATH"
    # Kokoro runs on CPU. Skipping ONNX Runtime's optional Linux CUDA payload
    # also avoids setup failures when a machine has a newer CUDA toolkit.
    $env:ONNXRUNTIME_NODE_INSTALL_CUDA = "skip"
    $installMode = "ci"
    Print-Info "Installing pinned kokoro-js dependencies into app/tts-runtime..."
    & $npmCmd $installMode --prefer-online --no-audit --no-fund --loglevel=error
    if ($LASTEXITCODE -ne 0) {
        Print-Fail "kokoro-js install failed."
        exit 1
    }
} finally {
    $env:PATH = $oldPath
    $env:ONNXRUNTIME_NODE_INSTALL_CUDA = $oldOrtCuda
    Pop-Location
}

Print-OK "Kokoro TTS runtime is ready."
