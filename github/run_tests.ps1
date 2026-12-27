# XR Stereo Video Pipeline
# Nheohagic LLC

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

Write-Host "Running CDC Display"

$RTL = "v4_async_cdc_displaytiming/rtl"
$TB = "v4_async_cdc_displaytiming/tb"
$SIM = "v4_async_cdc_displaytiming/sim"

New-Item -ItemType Directory -Force -Path $SIM | Out-Null

iverilog -g2012 -s tb_xr_cdc_display -o "$SIM/xr_cdc" "$RTL/async_fifo.sv" "$RTL/xr_cdc_display.sv" "$TB/tb_xr_cdc_display.sv"

if ($LASTEXITCODE -ne 0) {
    throw "CDC compilation failed"
}

vvp "$SIM/xr_cdc"

if ($LASTEXITCODE -ne 0) {
    throw "CDC simulation failed"
}

Write-Host "CDC Display Simulation Completed"
