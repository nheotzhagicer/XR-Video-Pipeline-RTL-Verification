$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$rtl = Join-Path $root "rtl"
$tb = Join-Path $root "tb"
$sim = Join-Path $root "sim"

New-Item -ItemType Directory -Force -Path $sim | Out-Null

$tests = @(
    "tb_xr_randomized",
    "tb_xr_streaming_stress",
    "tb_xr_reset_recovery",
    "tb_xr_fifo_backpressure",
    "tb_xr_ready_integration"
)

$passed = 0
$failed = 0

foreach ($test in $tests) {

    Write-Host ""
    Write-Host "================================"
    Write-Host "Running $test"
    Write-Host "================================"

    $output = Join-Path $sim "$test.vvp"
    $testbench = Join-Path $tb "$test.sv"

    $sources = @(
        (Join-Path $rtl "async_fifo.sv"),
        (Join-Path $rtl "xr_cdc_display.sv"),
        $testbench
    )

    & iverilog -g2012 -s $test -o $output @sources

    if ($LASTEXITCODE -ne 0) {
        Write-Host "COMPILE FAIL: $test" -ForegroundColor Red
        $failed++
        continue
    }

    $result = & vvp $output 2>&1
    $exitCode = $LASTEXITCODE

    $result | ForEach-Object { Write-Host $_ }

    $passFound = $result | Select-String "PASS:"
    $failFound = $result | Select-String "FAIL:"

    if ($exitCode -eq 0 -and $passFound -and -not $failFound) {
        Write-Host "PASS: $test" -ForegroundColor Green
        $passed++
    }
    else {
        Write-Host "FAIL: $test" -ForegroundColor Red
        $failed++
    }
}

Write-Host ""
Write-Host "================================"
Write-Host "XR V5 REGRESSION SUMMARY"
Write-Host "================================"
Write-Host "Passed: $passed"
Write-Host "Failed: $failed"
Write-Host "Total:  $($tests.Count)"

if ($failed -eq 0) {
    Write-Host "OVERALL RESULT: PASS" -ForegroundColor Green
    exit 0
}
else {
    Write-Host "OVERALL RESULT: FAIL" -ForegroundColor Red
    exit 1
}