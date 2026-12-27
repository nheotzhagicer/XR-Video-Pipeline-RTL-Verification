`timescale 1ns/1ps
module tb_xr_video_pipeline;
 localparam W=4,H=3,N=W*H;
 reg clk=0,rst_n=0;
 always #5 clk=~clk;
 reg left_valid=0,right_valid=0;
 reg [23:0] left_pixel=0,right_pixel=0;
 reg [7:0] left_frame_id=0,right_frame_id=0;
 reg [15:0] left_x=0,left_y=0,right_x=0,right_y=0;
 reg left_frame_start=0,left_line_start=0,right_frame_start=0,right_line_start=0;
 wire left_ready,right_ready;
 reg output_ready=1;
 wire valid_out;
 wire [23:0] left_pixel_out,right_pixel_out;
 wire [7:0] frame_id_out;
 wire [15:0] x_out,y_out;
 wire frame_start_out,line_start_out,hsync,vsync,active_video,stereo_frame_done,sync_error;
 xr_video_pipeline #(.WIDTH(W),.HEIGHT(H)) dut(.*);
 integer seen=0,errors=0,done=0,bad=0,cycles=0;
 integer i;
 reg [23:0] old_left,old_right;
 reg [15:0] old_x,old_y;
 reg old_fs,old_ls,old_hs,old_vs;
 reg [7:0] old_id;
 reg old_valid;
 function [7:0] bright;
  input [7:0] c;
  begin bright=(c>235)?255:c+20; end
 endfunction
 function [23:0] expected_l;
  input integer n;
  begin expected_l={bright(100+n),bright(150),bright(240)}; end
 endfunction
 function [23:0] expected_r;
  input integer n;
  begin expected_r={bright(255),bright(n),bright(50)}; end
 endfunction
 task send_left;
  input integer n;
  begin
   @(negedge clk);
   while(!left_ready) @(negedge clk);
   left_valid=1;left_pixel={8'(100+n),8'd150,8'd240};
   left_frame_id=8'd7;left_x=n%W;left_y=n/W;
   left_frame_start=(n==0);left_line_start=(n%W==0);
   @(negedge clk);left_valid=0;
  end
 endtask
 task send_right;
  input integer n;
  begin
   @(negedge clk);
   while(!right_ready) @(negedge clk);
   right_valid=1;right_pixel={8'd255,8'(n),8'd50};
   right_frame_id=8'd7;right_x=n%W;right_y=n/W;
   right_frame_start=(n==0);right_line_start=(n%W==0);
   @(negedge clk);right_valid=0;
  end
 endtask
 // Count transfers at the actual rising-edge ready/valid handshake.
 always @(posedge clk) begin
  if(rst_n) begin
   cycles=cycles+1;
   if(sync_error) bad=bad+1;
   if(valid_out && output_ready) begin
    if(seen>=N || frame_id_out!==7 || x_out!==(seen%W) || y_out!==(seen/W) ||
       left_pixel_out!==expected_l(seen) || right_pixel_out!==expected_r(seen) ||
       frame_start_out!==(seen==0) || line_start_out!==((seen%W)==0) ||
       hsync!==line_start_out || vsync!==frame_start_out || !active_video) begin
     $display("FAIL pixel %0d x=%0d y=%0d",seen,x_out,y_out);errors=errors+1;
    end
    seen=seen+1;
   end
   if(stereo_frame_done) done=done+1;
  end
 end
 initial begin
  $dumpfile("sim/xr_video.vcd");$dumpvars(0,tb_xr_video_pipeline);
  repeat(3) @(negedge clk);rst_n=1;
  for(i=0;i<N;i=i+1) send_left(i);
  repeat(2) @(negedge clk);
  if(seen!=0) begin $display("FAIL premature output");errors=errors+1; end
  for(i=0;i<N;i=i+1) send_right(i);
  // Force stalls during output; registered payload must hold.
  @(negedge clk);
  while(!valid_out) @(negedge clk);
  output_ready=0;
  old_left=left_pixel_out;old_right=right_pixel_out;
  old_x=x_out;old_y=y_out;old_id=frame_id_out;
  old_fs=frame_start_out;old_ls=line_start_out;
  old_hs=hsync;old_vs=vsync;
  repeat(3) begin
   @(negedge clk);
   if(left_pixel_out!==old_left || right_pixel_out!==old_right ||
      x_out!==old_x || y_out!==old_y || frame_id_out!==old_id ||
      frame_start_out!==old_fs || line_start_out!==old_ls ||
      hsync!==old_hs || vsync!==old_vs || !valid_out) begin
     $display("FAIL stalled payload changed");errors=errors+1;
   end
  end
  output_ready=1;
  repeat(N+8) @(negedge clk);
  if(seen!=N || done!=1) begin
   $display("FAIL totals seen=%0d done=%0d",seen,done);errors=errors+1;
  end
  if(errors==0) $display("PASS: %0d stereo pixels, frame ID 7, output stall",seen);
  else $fatal(1,"FAIL %0d errors",errors);
  $finish;
 end
 initial begin #100000;$fatal(1,"TIMEOUT");end
endmodule
