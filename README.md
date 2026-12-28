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

- [Verification Plan](docs/verification_plan.md)
- [Verification Results](docs/verification_results.md)

### Continuous Integration

RTL simulations are automatically compiled and executed
using Icarus Verilog through GitHub Actions.

The latest workflow status is displayed in the badge above.

## RTL Verification Waveforms

The following waveforms were captured using Surfer from
SystemVerilog simulations executed with Icarus Verilog.

## RTL Verification Waveforms

The following waveforms were generated using Icarus Verilog
and captured using Surfer.

### 1. RGB888 Stereo Synchronization

![RGB888 Stereo Synchronization](docs/waveforms/01_stereo_rgb888.png)

### 2. Ping-Pong Frame Buffering

![Ping-Pong Frame Buffering](docs/waveforms/02_pingpong_buffer.png)

### 3. Asynchronous FIFO Clock-Domain Crossing

![Asynchronous FIFO CDC](docs/waveforms/03a_fifo_cdc.png)

### 4. FIFO Stress Testing

![FIFO Stress Testing](docs/waveforms/03b_fifo_stress.png)

### 5. Physical Display Timing

![Physical Display Timing](docs/waveforms/04a_display_timing.png)

### 6. Stereo CDC Integration

![Stereo CDC Integration](docs/waveforms/04b_stereo_cdc_integration.png)

### 7. Horizontal Raster Timing

![Horizontal Raster Timing](docs/waveforms/04c_horizontal_timing.png)


## RTL Verification Waveforms

### RGB888 Stereo Synchronization
![RGB888 Stereo Synchronization](docs/waveforms/01_stereo_rgb888.png)

### Ping-Pong Frame Buffering
![Ping-Pong Frame Buffering](docs/waveforms/02_pingpong_buffer.png)

### Asynchronous FIFO CDC
![Asynchronous FIFO CDC](docs/waveforms/03a_fifo_cdc.png)

### FIFO Stress Testing
![FIFO Stress Testing](docs/waveforms/03b_fifo_stress.png)

### Physical Display Timing
![Physical Display Timing](docs/waveforms/04a_display_timing.png)

### Stereo CDC Integration
![Stereo CDC Integration](docs/waveforms/04b_stereo_cdc_integration.png)

### Horizontal Raster Timing
![Horizontal Raster Timing](docs/waveforms/04c_horizontal_timing.png)

