\# XR Stereo Video Pipeline: Verification Plan



\*\*Organization:\*\* Nheohagic LLC  

\*\*Language:\*\* SystemVerilog  

\*\*Simulator:\*\* Icarus Verilog  

\*\*Waveform Viewer:\*\* Surfer  

\*\*CI:\*\* GitHub Actions



\## 1. Verification Objectives



Verify the functional behavior of a simulated stereoscopic

RGB888 video-processing pipeline.



Primary verification objectives:



\- Pixel data integrity

\- Left/right stereo synchronization

\- FIFO buffering behavior

\- Asynchronous clock-domain crossing

\- Gray-code pointer transitions

\- FIFO full and empty conditions

\- Reset behavior

\- Raster display timing

\- Automated regression testing



\## 2. Verification Architecture



The project contains multiple generations of the video pipeline.



| Architecture | Verification Focus |

|---|---|

| 8-bit basic pipeline | Basic pixel processing |

| 24-bit pipeline | RGB888 pixel processing |

| Dual-buffer controller | Buffer synchronization |

| Synchronized RGB888 | Stereo synchronization |

| v2 ping-pong buffer | Frame buffering |

| v3 pipeline | Pipeline functionality |

| v3 stress test | Stress conditions |

| v4 asynchronous CDC | FIFO and display timing |

| Advanced FIFO stress | CDC FIFO behavior |



\## 3. Verification Methodology



\### Directed Testing



Directed testbenches exercise known operating conditions.



\### Randomized Testing



Randomized FIFO read/write requests exercise different

traffic conditions.



\### Scoreboard Checking



Accepted FIFO reads are compared against expected data

recorded from accepted writes.



\### Procedural Assertions



Gray-coded pointers are checked for illegal multi-bit

transitions.



\### Coverage Tracking



The FIFO verification environment tracks:



\- Accepted writes

\- Accepted reads

\- Full cycles

\- Empty cycles

\- Blocked writes

\- Blocked reads

\- Reset events

\- Verification errors



These counters provide scenario coverage evidence,

not standardized functional coverage percentages.



\## 4. Verification Limitations



\- Verification is simulation-based.

\- No physical FPGA implementation has been validated.

\- Formal verification has not been performed.

\- CDC timing constraints have not been physically analyzed.

\- Randomized testing does not guarantee exhaustive coverage.

\- Reset-related scoreboard behavior requires further refinement.



\## 5. Continuous Integration



GitHub Actions compiles and runs the RTL verification

testbenches using Icarus Verilog.



The regression suite contains nine simulation jobs.

