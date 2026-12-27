# XR Video Pipeline v4: asynchronous CDC and full raster timing

This is a **separate streaming CDC branch**, not a drop-in replacement for v3 ping-pong frame buffering.

## Features
- Three unrelated clocks: left input, right input, display pixel clock.
- Independent 16-entry (parameterizable) asynchronous FIFOs, each carrying a 64-bit stereo pixel packet (frame ID, x, y, RGB888).
- Binary/Gray pointers with two-flop pointer synchronization and full/empty detection.
- Display raster with configurable active width/height, horizontal and vertical front porch, sync width, and back porch.
- Active-high sync defaults (configurable polarity); active video, black blanking, underflow and coordinate/frame-ID mismatch indicators.
- Saturating brightness (+20) per RGB channel.

## Run from extracted project root (PowerShell)
```powershell
iverilog -g2012 -s tb_xr_cdc_display -o sim/xr_cdc rtl/async_fifo.sv rtl/xr_cdc_display.sv tb/tb_xr_cdc_display.sv
vvp sim/xr_cdc
surfer sim/xr_cdc_display.vcd
```

The testbench uses independent 14 ns, 22 ns, and 10 ns clock periods. It preloads 12 stereo pixel pairs, then checks a 4x3 active region with 2/2/2 horizontal and 1/1/1 vertical front-porch/sync/back-porch periods. Total raster = 10 x 6 = 60 pixel clocks.

## Hardware integration cautions
- **CDC is implemented structurally**, but this simulation does not prove metastability immunity. Apply CDC static analysis, Gray-bus max-delay/skew constraints, reset-domain crossing checks, and FPGA-specific dual-port RAM mapping before hardware deployment.
- The dual-clock RAM uses an asynchronous combinational read for simulation portability. Hardware may require a synchronous-read memory macro and corresponding pipeline adjustments.
- Display output is fixed-rate, so it cannot stall. If either FIFO is empty or IDs/coordinates disagree, the output is black for that active pixel and a status flag is asserted. Mismatched heads are *not* automatically discarded.
- `display_enable` must be driven synchronously to `pixel_clk`. In this demo, it is asserted only after the complete stereo frame is buffered.
- Reset is asynchronous assertion to all domains; synchronize deassertion separately in a production design.
- A physical display needs its specific panel/bridge timing specification and electrical interface. This is a generic parallel RGB raster timing generator, not HDMI, DisplayPort, MIPI DSI, or eDP PHY logic.
- FIFO depth is 16 entries for the 4x3 demo. Larger frames require a larger buffer or a source fast enough to sustain the display pixel rate.

## References
- Cummings, *Simulation and Synthesis Techniques for Asynchronous FIFO Design*, SNUG 2002: https://www-inst.eecs.berkeley.edu/~cs150/fa10/Collections/Papers/CummingsSNUG2002SJ_FIFO1.pdf
- AMD Video Timing Controller, control signals and timing: https://docs.amd.com/r/en-US/pg016_v_tc/Control-Signals-and-Timing


What's new
Feature	Implementation
Independent left/right input clocks	✅
Separate display pixel clock	✅
Asynchronous FIFOs	✅
Gray-coded FIFO pointers	✅
Two-stage pointer synchronizers	✅
Horizontal front/back porch	✅
Vertical front/back porch	✅
Configurable HSYNC/VSYNC pulses	✅
Active-video and blanking signals	✅
RGB888 brightness processing	✅
Underflow and synchronization error detection	✅

What to inspect in Surfer

Add these signals:

left_clk
right_clk
pixel_clk
left_ready
right_ready
active_video
hsync
vsync
x_out
y_out
left_pixel_out
right_pixel_out
underflow
sync_error

Most important: Confirm that pixels arriving on different clocks are transferred into the display clock domain and appear at the correct raster coordinates.