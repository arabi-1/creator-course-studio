# ============================================================================
# LessonSpool — Unified Static Analysis, Automated Test & Coverage Runner
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts/run_all_tests.ps1
# ============================================================================

$ErrorActionPreference = "Continue"
$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot

try {
  Write-Host "============================================================" -ForegroundColor Cyan
  Write-Host " LessonSpool — Unified QA Test & Coverage Suite" -ForegroundColor Cyan
  Write-Host "============================================================" -ForegroundColor Cyan

  # 1. Static Analysis
  Write-Host "`n[1/3] Running flutter analyze --no-pub..." -ForegroundColor Yellow
  $analyzeTimer = [System.Diagnostics.Stopwatch]::StartNew()
  flutter analyze --no-pub
  $analyzeExit = $LASTEXITCODE
  $analyzeTimer.Stop()

  if ($analyzeExit -ne 0) {
    Write-Host "FAIL: flutter analyze reported issues (exit code $analyzeExit)." -ForegroundColor Red
    exit $analyzeExit
  }
  Write-Host ("PASS: flutter analyze reported 0 issues ({0:N1}s)." -f $analyzeTimer.Elapsed.TotalSeconds) -ForegroundColor Green

  # 2. Full Test Suite + LCOV Coverage
  Write-Host "`n[2/3] Running flutter test --no-pub --coverage across all suites..." -ForegroundColor Yellow
  $testTimer = [System.Diagnostics.Stopwatch]::StartNew()
  flutter test --no-pub --coverage
  $testExit = $LASTEXITCODE
  $testTimer.Stop()

  if ($testExit -ne 0) {
    Write-Host "FAIL: One or more Flutter tests failed (exit code $testExit)." -ForegroundColor Red
    exit $testExit
  }
  Write-Host ("PASS: 100% of Flutter test suites passed ({0:N1}s)." -f $testTimer.Elapsed.TotalSeconds) -ForegroundColor Green

  # 3. Coverage & Artifact Summary
  Write-Host "`n[3/3] Aggregating coverage and build artifact metrics..." -ForegroundColor Yellow
  $lcovPath = Join-Path $repoRoot "coverage\lcov.info"
  $coverageLine = "N/A (coverage/lcov.info not found)"
  if (Test-Path $lcovPath) {
    $totalLines = 0
    $hitLines = 0
    $fileCount = 0
    Get-Content $lcovPath | ForEach-Object {
      if ($_ -match '^SF:') { $fileCount += 1 }
      elseif ($_ -match '^LF:(\d+)$') { $totalLines += [int]$matches[1] }
      elseif ($_ -match '^LH:(\d+)$') { $hitLines += [int]$matches[1] }
    }
    if ($totalLines -gt 0) {
      $pct = [Math]::Round(($hitLines / $totalLines) * 100, 2)
      $coverageLine = "$pct% ($hitLines / $totalLines lines across $fileCount Dart files)"
    }
  }

  $apkSummary = "Not built"
  $apkPath = Join-Path $repoRoot "build\app\outputs\flutter-apk\app-release.apk"
  if (Test-Path $apkPath) {
    $apkMb = [Math]::Round(((Get-Item $apkPath).Length / 1MB), 2)
    $apkSummary = "$apkMb MB"
  }

  $webSummary = "Not built"
  $webDir = Join-Path $repoRoot "build\web"
  if (Test-Path $webDir) {
    $webTotalMb = [Math]::Round((((Get-ChildItem -Recurse -File $webDir | Measure-Object -Property Length -Sum).Sum) / 1MB), 2)
    $mainJsPath = Join-Path $webDir "main.dart.js"
    $mainJsMb = if (Test-Path $mainJsPath) { [Math]::Round(((Get-Item $mainJsPath).Length / 1MB), 2) } else { 0 }
    $webSummary = "$webTotalMb MB total (main.dart.js: $mainJsMb MB)"
  }

  $testFileCount = (Get-ChildItem -Recurse -File (Join-Path $repoRoot "test") -Filter "*_test.dart").Count

  Write-Host "`n============================================================" -ForegroundColor Cyan
  Write-Host " LessonSpool QA Execution Summary" -ForegroundColor Cyan
  Write-Host "============================================================" -ForegroundColor Cyan
  Write-Host (" Static Analysis : PASS (0 issues, {0:N1}s)" -f $analyzeTimer.Elapsed.TotalSeconds) -ForegroundColor Green
  Write-Host (" Test Suites     : PASS ($testFileCount test files, {0:N1}s)" -f $testTimer.Elapsed.TotalSeconds) -ForegroundColor Green
  Write-Host (" Line Coverage   : $coverageLine") -ForegroundColor White
  Write-Host (" Release APK     : $apkSummary") -ForegroundColor White
  Write-Host (" Web Bundle      : $webSummary") -ForegroundColor White
  Write-Host "============================================================" -ForegroundColor Cyan
  exit 0
} finally {
  Pop-Location
}
