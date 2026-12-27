# XR Video Pipeline RTL Verification

Independent RGB888 left/right frame buffers, raster-order checking, stereo release after both frames are complete, saturating brightness (+20), and self-checking Icarus Verilog testbench.

## Run from the project root (PowerShell)

```powershell
iverilog -g2012 -s tb_xr_video_pipeline -o sim/xr_sim rtl/xr_video_pipeline.sv tb/tb_xr_video_pipeline.sv
vvp sim/xr_sim
surfer sim/xr_video.vcd
```

The testbench sends all 12 left pixels before the right stream, injects one malformed right pixel, and checks 12 synchronized output pairs.

## Waveform signals

Inspect `left_ready`, `right_ready`, `dut.lfull`, `dut.rfull`, `dut.emitting`, `dut.out_idx`, `valid_out`, `x_out`, `y_out`, `frame_start_out`, `line_start_out`, `sync_error`, and `stereo_frame_done`.

## Contract / limitations

- Single shared clock; one buffer per eye, one frame in flight.
- Each eye must send pixels in raster order, starting at (0,0). `valid` indicates a presented sample; it is accepted only when `ready` is high.
- Malformed accepted samples are ignored and raise a one-cycle `sync_error`. There is no timeout for a missing eye frame.
- `valid_out` is asserted for each synchronized output pixel. `stereo_frame_done` pulses with the final pixel.
- No continuous overlapping capture/output, frame IDs, CDC, backpressure on output, or actual physical display timing yet.


Most important verification

The left-eye frame finishes arriving before the right-eye frame begins.

Despite this delay, the pipeline should:

Store the complete left frame.
Store the complete right frame.
Wait until both buffers are full.
Output synchronized left/right pixel pairs.
Release both buffers for another frame.

The testbench also injects an invalid right-eye pixel and checks that the controller rejects it.