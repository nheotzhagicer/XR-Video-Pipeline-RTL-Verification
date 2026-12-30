# XR Stereo Video Pipeline RTL Verification Matrix



**Organization:** Nheohagic LLC  

**Project:** XR Video Pipeline RTL Verification  

**Language:** SystemVerilog  

**Simulator:** Icarus Verilog  

**Waveform Viewer:** Surfer  

**CI:** GitHub Actions



## 1. Verification Overview



This project implements and verifies several generations of a

stereoscopic RGB888 video-processing pipeline.



Verification focuses on:



- RGB888 pixel processing

- Left/right stereo synchronization

- Frame buffering

- Backpressure handling

- Asynchronous clock-domain crossing

- Gray-code pointer synchronization

- FIFO boundary conditions

- Randomized FIFO stress testing

- Reset recovery

- Physical raster/display timing



## 2. Verification Matrix



| ID | Feature | Verification Objective | Expected Behavior | Evidence |
|---|---|---|---|---|
| V01 | RGB888 Processing | Verify 24-bit stereo pixel processing | Correct RGB888 output values | [View Waveform](waveforms/01_stereo_rgb888.png) |
| V02 | Stereo Synchronization | Verify left/right pixel alignment | Matching coordinates and valid output | [View Waveform](waveforms/01_stereo_rgb888.png) |
| V03 | Pipeline Latency | Verify registered pixel propagation | Output corresponds to earlier input pixels | [View Waveform](waveforms/01_stereo_rgb888.png) |
| V04 | Ping-Pong Buffering | Verify alternating frame-buffer operation | Frames stored and played in the intended order | [View Waveform](waveforms/02_pingpong_buffer.png) |
| V05 | Frame Identification | Verify stereo frame IDs | Output frame ID matches the synchronized frame | [View Waveform](waveforms/02_pingpong_buffer.png) |
| V06 | Backpressure | Verify output stalls | Output payload remains stable during stalls | [View Waveform](waveforms/02_pingpong_buffer.png) |
| V07 | Asynchronous FIFO | Verify independent clock domains | Correct write/read operation across clock domains | [View Waveform](waveforms/03a_fifo_cdc.png) |
| V08 | Gray-Code Pointers | Verify pointer encoding and synchronization | Pointer updates propagate through synchronization stages | [View Waveform](waveforms/03a_fifo_cdc.png) |
| V09 | FIFO Full/Empty | Verify FIFO boundary behavior | Writes and reads are appropriately controlled | [View Waveform](waveforms/03b_fifo_stress.png) |
| V10 | FIFO Stress | Verify operation under variable traffic | Data ordering and integrity maintained | [View Waveform](waveforms/03b_fifo_stress.png) |
| V11 | Error Detection | Monitor verification failures | Error counters remain zero for passing tests | [View Waveform](waveforms/03b_fifo_stress.png) |
| V12 | Horizontal Timing | Verify horizontal raster progression | Correct horizontal counter and HSYNC behavior | [View Waveform](waveforms/04c_horizontal_timing.png) |
| V13 | Vertical Timing | Verify vertical raster progression | Correct vertical counter and VSYNC behavior | [View Waveform](waveforms/04a_display_timing.png) |
| V14 | Active Video | Verify display enable intervals | Pixel output occurs during intended active regions | [View Waveform](waveforms/04a_display_timing.png) |
| V15 | Stereo CDC Integration | Verify independent stereo input clocks | FIFO buffering and stereo pairing operate correctly | [View Waveform](waveforms/04b_stereo_cdc_integration.png) |
| V16 | Underflow Monitoring | Verify underflow indication | Underflow is detected when expected | [View Waveform](waveforms/03b_fifo_stress.png) |
## 3. Testbench and Evidence Mapping



| Project Directory | Verification Focus | Evidence |
|---|---|---|
| `synchronized_rgb888/` | Stereo synchronization and RGB888 processing | `01_stereo_rgb888.png` |
| `v2_pingpongbuff_pipeline/` | Frame buffering and backpressure | `02_pingpong_buffer.png` |
| `verification/` | FIFO stress verification | `03a_fifo_cdc.png`, `03b_fifo_stress.png` |
| `v4_async_cdc_displaytiming/` | Asynchronous CDC and physical display timing | `04a_display_timing.png`, `04b_stereo_cdc_integration.png`, `04c_horizontal_timing.png` |
## 4. Verification Methodology



### Directed Testing



Directed stimulus exercises defined conditions including:



- Stereo frame alignment

- Pixel coordinate progression

- Frame-buffer transitions

- Output backpressure

- Raster synchronization



### Stress Testing



FIFO stress verification exercises variable read/write activity

and monitors:



- Full and empty conditions

- Blocked operations

- Pointer progression

- Data integrity

- Reset behavior



### Clock-Domain Crossing



Asynchronous FIFO verification examines:



- Independent read and write clocks

- Gray-code pointer progression

- Two-stage pointer synchronization

- FIFO full/empty signaling



Waveform simulation demonstrates logical CDC behavior.

It does not replace static CDC analysis, metastability

analysis, or hardware timing verification.



## 5. Verification Results



The repository includes an automated GitHub Actions RTL

regression workflow.



Workflow file:



`.github/workflows/rtl-tests.yml`



The current workflow status is displayed in the main README.



A passing workflow indicates that the tests executed by that

workflow completed successfully.



Additional verification objectives may require separate

directed tests, assertions, or coverage analysis.



## 6. Verification Evidence



Waveform screenshots are available in:



`docs/waveforms/`



The screenshots document observable simulation behavior.



For authoritative verification results, refer to the

corresponding testbench checks and GitHub Actions logs.



## 7. Future Verification Enhancements



- SystemVerilog assertions

- Functional coverage tracking

- Expanded randomized testing

- Parameterized resolution testing

- Additional frame-boundary corner cases

- Automated waveform regression checks

- FPGA implementation and hardware validation



---



**Nheohagic LLC**  

XR Stereo Video Pipeline RTL Verification Portfolio



