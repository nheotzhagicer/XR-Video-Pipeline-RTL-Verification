@'
# XR Video Pipeline RTL Verification

[![RTL Verification](https://github.com/nheotzhagicer/XR-Video-Pipeline-RTL-Verification/actions/workflows/rtl-tests.yml/badge.svg?branch=main)](https://github.com/nheotzhagicer/XR-Video-Pipeline-RTL-Verification/actions/workflows/rtl-tests.yml)

**Developed by Nheohagic LLC**

SystemVerilog RTL design and verification of a stereoscopic
video-processing pipeline for extended reality (XR) applications.

### Verification Features

- RGB888 stereoscopic video processing
- Left/right stereo synchronization
- Ping-pong frame buffering
- Asynchronous FIFO clock-domain crossing
- Gray-code pointer synchronization
- FIFO stress testing
- Output backpressure verification
- Physical raster and display timing
- Automated RTL verification using GitHub Actions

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
```

## Automated RTL Verification

This project includes a nine-job GitHub Actions regression
suite covering multiple generations of the XR stereo
video-processing pipeline.

Verification includes:

- RGB888 pixel processing
- Stereo synchronization
- Frame buffering
- Asynchronous clock-domain crossing
- Gray-code pointer checking
- FIFO boundary conditions
- Randomized FIFO stress testing
- Reset recovery
- Raster display timing

### Verification Documentation

- docs/VERIFICATION_MATRIX.md
- docs/verification_plan.md
- docs/verification_results.md

### Continuous Integration

RTL simulations are automatically compiled and executed
using Icarus Verilog through GitHub Actions.

The latest workflow status is displayed in the badge above.

## V5 Advanced RTL Verification

The v5 verification environment extends the v4 architecture with
randomized testing, multi-frame verification, reset recovery,
and FIFO backpressure testing.

### Verification Results

| Test | Verification Area | Local Result |
|---|---|---|
| v5.1 | Randomized stereo RGB888 verification | PASS |
| v5.2 | Three-frame verification with preloaded FIFOs | PASS |
| v5.3 | Reset recovery verification | PASS |
| v5.4 | FIFO overflow and backpressure | PASS |
| v5.5 | Integration-level FIFO backpressure | PASS |

### Automated Regression

All five v5 tests passed locally using Icarus Verilog.

Run the complete regression from Windows PowerShell:

```powershell
.\v5_advanced_verification\run_v5_regression.ps1


## RTL Verification Waveforms

### 1. RGB888 Stereo Synchronization
<img src="docs/waveforms/01_stereo_rgb888.png" width="900" alt="RGB888 Stereo Synchronization">

### 2. Ping-Pong Frame Buffering
<img src="docs/waveforms/02_pingpong_buffer.png" width="900" alt="Ping-Pong Frame Buffering">

### 3. Asynchronous FIFO CDC
<img src="docs/waveforms/03a_fifo_cdc.png" width="900" alt="Asynchronous FIFO CDC">

### 4. FIFO Stress Testing
<img src="docs/waveforms/03b_fifo_stress.png" width="900" alt="FIFO Stress Testing">

### 5. Physical Display Timing
<img src="docs/waveforms/04a_display_timing.png" width="900" alt="Physical Display Timing">

### 6. Stereo CDC Integration
<img src="docs/waveforms/04b_stereo_cdc_integration.png" width="900" alt="Stereo CDC Integration">

### 7. Horizontal Raster Timing
<img src="docs/waveforms/04c_horizontal_timing.png" width="900" alt="Horizontal Raster Timing">
