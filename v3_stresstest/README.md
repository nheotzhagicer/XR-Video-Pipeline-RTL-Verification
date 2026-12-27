# XR Stereo RTL Verification v3: Multi-frame stress regression

Preserves the working v2 RTL and original single-frame testbench, adding `tb_xr_stress.sv`.

## PowerShell commands (project root)

Single-frame regression:
```powershell
iverilog -g2012 -s tb_xr_video_pipeline -o sim/xr_sim rtl/xr_video_pipeline.sv tb/tb_xr_video_pipeline.sv
vvp sim/xr_sim
```

Multi-frame stress regression:
```powershell
iverilog -g2012 -s tb_xr_stress -o sim/xr_stress rtl/xr_video_pipeline.sv tb/tb_xr_stress.sv
vvp sim/xr_stress
surfer sim/xr_stress.vcd
```

## Stress test scenarios

- Fill both left banks, check `left_ready=0`.
- Supply right frame ID 8 before right frame ID 7, verify matched output frame IDs 8 then 7.
- Randomized output stalls using reproducible LFSR; verify payload remains stable.
- Supply unmatched IDs 10 and 11; verify no output.
- Reset with unmatched complete frames, then reset again during a partial frame.
- Verify recovery with frame ID 12, RGB888 brightness, raster coordinates, line/frame markers, and 36 total pixel transfers.

## Limitations

This is a simulation regression, not full hardware qualification. The RTL still uses a **single clock** and simplified HSYNC/VSYNC markers, not a true asynchronous CDC bridge or physical video timing generator. No automatic stale-frame eviction or frame-ID wrap policy.

What's included
Verification scenario	Included
Multiple consecutive stereo frames	✅
Different left/right arrival times	✅
Ping-pong buffer switching	✅
Randomized output stalls	✅
Frame-ID mismatch detection	✅
Buffer-full backpressure	✅
Reset during incomplete frames	✅
Recovery after reset	✅
RGB888 output scoreboard	✅

