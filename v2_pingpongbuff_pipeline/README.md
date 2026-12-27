# XR Stereo RTL Pipeline v2 (experimental)

## Implemented
- Two RGB888 frame banks per eye (ping-pong), with independent input acceptance.
- Per-frame 8-bit IDs, exact-ID matching across eyes.
- Ready/valid output, stable payload during stalls, brightness +20 saturation.
- Raster coordinate and frame/line marker checks; error pulse.
- Simplified `hsync` and `vsync` markers (not a physical display timing generator).
- Self-checking 4x3 simulation with staggered inputs and output stalls.

## Run from project root
```powershell
iverilog -g2012 -s tb_xr_video_pipeline -o sim/xr_sim rtl/xr_video_pipeline.sv tb/tb_xr_video_pipeline.sv
vvp sim/xr_sim
surfer sim/xr_video.vcd
```

## Important limitations
- **Single clock only**: independent clock-domain crossing (CDC) is NOT implemented. For real asynchronous input/display clocks, use proven asynchronous FIFOs and dual-clock RAM with Gray-coded pointers and appropriate timing constraints.
- `hsync`/`vsync` are simplified first-pixel/first-line markers, not blanking, porch, or sync-pulse timing.
- Only two banks per eye; frame-ID mismatch can block output indefinitely. No timeout, stale-frame eviction, frame-ID wrap handling, or reset-mid-frame recovery test.
- This is simulation-oriented RTL, not hardware-ready. Testbench covers one staggered stereo frame and a stall; multi-frame stress and synthesis are still needed.

## v2.1 testbench correction
Output scoreboard now counts transfers at `posedge clk` when `valid_out && output_ready`. This avoids double-counting a held output pixel during a stall.

✅ Verified features
Feature	Result
RGB888 stereo pixel processing	PASS
Left/right frame synchronization	PASS
Frame ID matching (ID 7)	PASS
Pixel coordinate tracking	PASS
Output ready/valid handshaking	PASS
Output stall handling	PASS
12 stereo pixel pairs	PASS

Your testbench successfully verified that the pipeline:

Processes left-eye and right-eye RGB888 pixels.
Matches the two streams using frame IDs.
Produces the expected pixel coordinates.
Preserves output data during a stall.
Completes a synchronized 4 × 3 stereo frame.