          LEFT EYE                  RIGHT EYE
         RGB888 Input              RGB888 Input
              |                         |
              v                         v
       Left Pixel Register      Right Pixel Register
              |                         |
              v                         v
       Brightness +20           Brightness +20
              |                         |
              v                         v
       Left RGB Output          Right RGB Output
              |                         |
              +------------+------------+
                           |
                           v
                Stereo Synchronization
                       Checker
                           |
                           v
                  sync_error Signal
				 
				 
				 
What this RTL now does

Left and right streams: Processes two independent 24-bit RGB pixels simultaneously.

Frame start: Indicates the first pixel of a frame, at (0,0).

Line start: Indicates the first pixel of each line, where x = 0.

Coordinates: Carries the pixel's x and y positions through the pipeline.

Synchronization: Detects mismatches between left and right stream metadata.

If synchronization fails, the pipeline suppresses that pixel pair by deasserting valid_out.


I recommend displaying the following signals in this order.

Signal	Expected behavior
clk	Regular 10 ns clock
rst_n	Reset releases
left_valid	Left input activity
right_valid	Right input activity
left_pixel	Left RGB888 pixel
right_pixel	Right RGB888 pixel
left_x	Left horizontal coordinate
right_x	Right horizontal coordinate
left_y	Left vertical coordinate
right_y	Right vertical coordinate
left_frame_start	HIGH at (0,0)
left_line_start	HIGH when x = 0
valid_out	Processed pixel pair is valid
left_pixel_out	Processed left pixel
right_pixel_out	Processed right pixel
x_out	Output horizontal coordinate
y_out	Output vertical coordinate
sync_error	HIGH on deliberate mismatch

What to verify in the waveforms
A. Frame synchronization

At the beginning of the frame:

left_x = 0
right_x = 0
left_y = 0
right_y = 0
Both frame-start signals HIGH

The corresponding frame_start_out should be HIGH when the first processed pixel becomes valid.

B. Line synchronization

At the beginning of every line:

x = 0
line_start = 1

For our 4 × 3 test frame, line starts occur at:

(0,0)
(0,1)
(0,2)

C. Pixel coordinates

You should see coordinates progress through:

(0,0) (1,0) (2,0) (3,0)
(0,1) (1,1) (2,1) (3,1)
(0,2) (1,2) (2,2) (3,2)

The output coordinates should follow the corresponding input coordinates through the pipeline.

D. Synchronization error detection

Near the end of the simulation, the testbench deliberately sends:

Left eye:

x = 1
y = 0

Right eye:

x = 2
y = 0

Because the coordinates differ:

sync_error = 1;
You should see sync_error pulse HIGH.

The mismatched pair should not produce a valid output.


Verify:
Left RGB888 processing	PASS
Right RGB888 processing	PASS
RGB brightness saturation	Implemented; add dedicated edge tests
Stereo pixel alignment	PASS
Frame-start propagation	PASS
Line-start propagation	PASS
X coordinate propagation	PASS
Y coordinate propagation	PASS
Synchronization mismatch detection	PASS
Mismatched pixel rejection	PASS
Two-stage pipeline latency	Preserved

One important limitation: This version checks simultaneous stereo samples and their metadata. It doesn't yet buffer streams, 
recover from misalignment, or verify complete frame sequences independently. The current testbench also sends pixels with 
gaps between them rather than testing full-throughput operation.