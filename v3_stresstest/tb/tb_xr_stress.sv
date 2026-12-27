`timescale 1ns/1ps
module tb_xr_stress;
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
 integer errors=0, transfers=0, frames_done=0, stall_cycles=0, cycles=0;
 integer i;
 reg [15:0] lfsr=16'hACE1;
 reg prev_stall=0;
 reg [23:0] hold_l,hold_r;
 reg [7:0] hold_id;
 reg [15:0] hold_x,hold_y;
 reg hold_fs,hold_ls,hold_hs,hold_vs,hold_av;
 reg [7:0] expected_id;
 integer expected_n;

 function [7:0] bright;
  input [7:0] c;
  begin bright=(c>235)?255:c+8'd20; end
 endfunction
 function [23:0] input_l;
  input integer id,n;
  begin input_l={8'(id*7+n),8'd150,8'd240}; end
 endfunction
 function [23:0] input_r;
  input integer id,n;
  begin input_r={8'd255,8'(id+n),8'd50}; end
 endfunction
 function [23:0] expected_l;
  input integer id,n;
  reg [23:0] p;
  begin p=input_l(id,n); expected_l={bright(p[23:16]),bright(p[15:8]),bright(p[7:0])}; end
 endfunction
 function [23:0] expected_r;
  input integer id,n;
  reg [23:0] p;
  begin p=input_r(id,n); expected_r={bright(p[23:16]),bright(p[15:8]),bright(p[7:0])}; end
 endfunction

 // Input samples are presented on falling edges, held through one rising edge.
 task send_left;
  input integer id,n;
  begin
   @(negedge clk);
   while(!left_ready) @(negedge clk);
   left_valid=1;left_pixel=input_l(id,n);left_frame_id=id;
   left_x=n%W;left_y=n/W;
   left_frame_start=(n==0);left_line_start=(n%W==0);
   @(negedge clk);left_valid=0;
  end
 endtask
 task send_right;
  input integer id,n;
  begin
   @(negedge clk);
   while(!right_ready) @(negedge clk);
   right_valid=1;right_pixel=input_r(id,n);right_frame_id=id;
   right_x=n%W;right_y=n/W;
   right_frame_start=(n==0);right_line_start=(n%W==0);
   @(negedge clk);right_valid=0;
  end
 endtask
 task left_frame;
  input integer id;
  integer j;
  begin for(j=0;j<N;j=j+1) send_left(id,j); end
 endtask
 task right_frame;
  input integer id;
  integer j;
  begin for(j=0;j<N;j=j+1) send_right(id,j); end
 endtask

 // Sample the ready/valid handshake at posedge, before RTL NBA updates.
 // LFSR controls stalls for the following clock cycle.
 always @(posedge clk) begin
  if(!rst_n) begin
   output_ready<=1;prev_stall=0;lfsr<=16'hACE1;
  end else begin
   cycles=cycles+1;
   lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};
   output_ready<=lfsr[0] | lfsr[3];
   if(prev_stall) begin
    if(!valid_out || left_pixel_out!==hold_l || right_pixel_out!==hold_r ||
       frame_id_out!==hold_id || x_out!==hold_x || y_out!==hold_y ||
       frame_start_out!==hold_fs || line_start_out!==hold_ls ||
       hsync!==hold_hs || vsync!==hold_vs || active_video!==hold_av) begin
      $display("FAIL: payload changed during stall at cycle %0d",cycles);errors=errors+1;
    end
   end
   prev_stall=valid_out && !output_ready;
   if(prev_stall) begin
    stall_cycles=stall_cycles+1;
    hold_l=left_pixel_out;hold_r=right_pixel_out;
    hold_id=frame_id_out;hold_x=x_out;hold_y=y_out;
    hold_fs=frame_start_out;hold_ls=line_start_out;
    hold_hs=hsync;hold_vs=vsync;hold_av=active_video;
   end
   if(valid_out && output_ready) begin
    // Expected completed frame order: 8, 7, then 12 after reset.
    expected_id=(transfers/N==0)?8:(transfers/N==1)?7:12;
    expected_n=transfers%N;
    if(transfers>=3*N || frame_id_out!==expected_id ||
       x_out!==(expected_n%W) || y_out!==(expected_n/W) ||
       frame_start_out!==(expected_n==0) ||
       line_start_out!==((expected_n%W)==0) ||
       hsync!==line_start_out || vsync!==frame_start_out || !active_video ||
       left_pixel_out!==expected_l(expected_id,expected_n) ||
       right_pixel_out!==expected_r(expected_id,expected_n)) begin
      $display("FAIL transfer=%0d frame=%0d x=%0d y=%0d",transfers,frame_id_out,x_out,y_out);
      errors=errors+1;
    end
    transfers=transfers+1;
   end
   if(stereo_frame_done) frames_done=frames_done+1;
  end
 end

 initial begin
  $dumpfile("sim/xr_stress.vcd");$dumpvars(0,tb_xr_stress);
  repeat(3) @(negedge clk);rst_n=1;
  // Fill both left banks, demonstrating input backpressure.
  left_frame(7);
  left_frame(8);
  @(negedge clk);
  if(left_ready!==0 || transfers!=0) begin
   $display("FAIL: two left buffers should be full without output");errors=errors+1;
  end
  // Right frame 8 arrives first. Frame 7 is mismatched until its partner arrives.
  right_frame(8);
  // While frame 8 outputs, right frame 7 can fill the second bank.
  right_frame(7);
  wait(frames_done==2);
  repeat(3) @(negedge clk);
  if(transfers!=2*N || left_ready!==1 || right_ready!==1) begin
   $display("FAIL after two frames transfers=%0d",transfers);errors=errors+1;
  end
  // Mismatched complete frame IDs must not produce any output.
  left_frame(10);
  right_frame(11);
  repeat(8) @(negedge clk);
  if(transfers!=2*N) begin
   $display("FAIL: unmatched frame IDs were output");errors=errors+1;
  end
  // Reset discards unmatched buffered frames.
  @(negedge clk);rst_n=0;
  repeat(3) @(negedge clk);
  left_valid=0;right_valid=0;
  rst_n=1;
  // Reset again in the middle of a partially received frame.
  for(i=0;i<3;i=i+1) send_left(12,i);
  @(negedge clk);rst_n=0;
  repeat(3) @(negedge clk);rst_n=1;
  // New matching frame must start cleanly at (0,0).
  left_frame(12);
  right_frame(12);
  wait(frames_done==3);
  repeat(3) @(negedge clk);
  if(transfers!=3*N || stall_cycles==0) begin
   $display("FAIL totals transfers=%0d stalls=%0d",transfers,stall_cycles);errors=errors+1;
  end
  if(errors==0) $display("STRESS PASS: %0d transfers, %0d completed frames, %0d stall cycles",transfers,frames_done,stall_cycles);
  else $fatal(1,"STRESS FAIL: %0d errors",errors);
  $finish;
 end
 initial begin #200000;$fatal(1,"STRESS TIMEOUT");end
endmodule
