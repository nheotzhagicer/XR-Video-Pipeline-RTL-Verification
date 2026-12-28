@'
# XR Stereo Video Pipeline: RTL Design and Verification

[![RTL Verification](https://github.com/nheotzhagicer/XR-Video-Pipeline-RTL-Verification/actions/workflows/rtl-tests.yml/badge.svg)](https://github.com/nheotzhagicer/XR-Video-Pipeline-RTL-Verification/actions/workflows/rtl-tests.yml)

**Organization:** Nheohagic LLC  
**Website:** https://www.nheo.pro  
**Project Type:** FPGA/RTL Engineering Portfolio

## Overview

A simulation-based stereoscopic RGB888 video-processing pipeline developed using SystemVerilog.

The project demonstrates:

- Independent left-eye and right-eye video streams
- Asynchronous clock-domain crossing
- FIFO-based buffering
- Stereo synchronization
- RGB888 pixel processing
- Raster display timing
- Self-checking RTL verification

## Technologies

- SystemVerilog
- Icarus Verilog
- Surfer waveform viewer
- PowerShell
- GitHub Actions

## Architecture

The project includes multiple implementation stages:

- Basic 8-bit video pipeline
- 24-bit RGB processing
- Synchronized RGB888 processing
- Dual-buffer synchronization
- v2 ping-pong buffering
- v3 stress testing
- v4 asynchronous CDC and display timing

The v4 implementation is the featured architecture.

## Verification Results

The v4 CDC display simulation completed successfully.

| Metric | Result |
|---|---|
| Pixel format | RGB888 |
| Stereo pixels verified | 12 |
| Raster clocks | 60 |
| Independent clock domains | 3 |
| Simulation result | PASS |

### Run Verification

From the project root in Windows PowerShell:

```powershell
.\github\run_tests.ps1