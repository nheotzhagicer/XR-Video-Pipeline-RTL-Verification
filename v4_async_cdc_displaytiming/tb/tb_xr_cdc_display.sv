`timescale 1ns/1ps
module tb_xr_cdc_display;
 localparam W=4,H=3,HT=10,VT=6;
 reg rst_n=0;
 reg left_clk=0,right_clk=0,pixel_clk=0;
 always #7 left_clk=~left_clk;
 always #11 right_clk=~right_clk;
 always #5 pixel_clk=~pixel_clk;
 reg left_valid=0,right_valid=0;
 reg [23:0] left_pixel=0,right_pixel=0;
 reg [7:0] left_frame_id=0,right_frame_id=0;
 reg [15:0] left_x=0,left_y=0,right_x=0,right_y=0;
 wire left_ready,right_ready;
 reg display_enable=0;
 wire [23:0] left_pixel_out,right_pixel_out;
 wire [7:0] frame_id_out;
 wire [15:0] x_out,y_out;
 wire active_video,hsync,vsync,underflow,sync_error,frame_done;
 integer errors=0,active_count=0,sync_h_count=0,sync_v_count=0;
 integer k,x,y,i;
 xr_cdc_display #(.WIDTH(W),.HEIGHT(H),.HFP(2),.HSW(2),.HBP(2),
   .VFP(1),.VSW(1),.VBP(1),.FIFO_AW(4)) dut(.*);
 function [7:0] bright;
  input [7:0] c;
  begin bright=(c>235)?255:c+8'd20;end
 endfunction
 function [23:0] left_expected;
  input integer n;
  begin left_expected={bright(100+n),bright(150),bright(240)};end
 endfunction
 function [23:0] right_expected;
  input integer n;
  begin right_expected={bright(255),bright(n),bright(50)};end
 endfunction
 task send_left;
  input integer n;
  begin
   @(negedge left_clk);
   if(!left_ready) $fatal(1,"left FIFO full");
   left_valid=1;left_frame_id=8'd9;
   left_x=n%W;left_y=n/W;
   left_pixel={8'(100+n),8'd150,8'd240};
   @(negedge left_clk);left_valid=0;
  end
 endtask
 task send_right;
  input integer n;
  begin
   @(negedge right_clk);
   if(!right_ready) $fatal(1,"right FIFO full");
   right_valid=1;right_frame_id=8'd9;
   right_x=n%W;right_y=n/W;
   right_pixel={8'd255,8'(n),8'd50};
   @(negedge right_clk);right_valid=0;
  end
 endtask
 initial begin
  $dumpfile("sim/xr_cdc_display.vcd");
  $dumpvars(0,tb_xr_cdc_display);
  repeat(4) @(negedge pixel_clk);
  rst_n=1;
  // Fill independent CDC FIFOs with a complete stereo frame.
  for(i=0;i<W*H;i=i+1) send_left(i);
  for(i=0;i<W*H;i=i+1) send_right(i);
  repeat(8) @(negedge pixel_clk); // allow Gray-pointer synchronization
  display_enable=1;
  for(k=0;k<HT*VT;k=k+1) begin
   @(posedge pixel_clk);#1;
   x=k%HT;y=k/HT;
   if(x_out!==x || y_out!==y ||
      hsync!==((x>=W+2)&&(x<W+4)) ||
      vsync!==((y>=H+1)&&(y<H+2)) ||
      frame_done!==(k==HT*VT-1)) begin
    $display("FAIL timing k=%0d x=%0d y=%0d HS=%b VS=%b",k,x_out,y_out,hsync,vsync);
    errors=errors+1;
   end
   if(hsync) sync_h_count=sync_h_count+1;
   if(vsync) sync_v_count=sync_v_count+1;
   if(x<W && y<H) begin
    active_count=active_count+1;
    if(!active_video || underflow || sync_error || frame_id_out!==9 ||
       left_pixel_out!==left_expected(y*W+x) ||
       right_pixel_out!==right_expected(y*W+x)) begin
     $display("FAIL pixel (%0d,%0d) L=%h R=%h underflow=%b mismatch=%b",x,y,left_pixel_out,right_pixel_out,underflow,sync_error);
     errors=errors+1;
    end
   end else if(active_video || left_pixel_out!==0 || right_pixel_out!==0) begin
    $display("FAIL blanking at (%0d,%0d)",x,y);errors=errors+1;
   end
  end
  if(active_count!=12 || sync_h_count!=12 || sync_v_count!=10) begin
   $display("FAIL totals active=%0d hsync=%0d vsync=%0d",active_count,sync_h_count,sync_v_count);
   errors=errors+1;
  end
  if(errors==0) $display("CDC DISPLAY PASS: 12 RGB888 stereo pixels, 60 raster clocks, 3 asynchronous clocks");
  else $fatal(1,"CDC DISPLAY FAIL: %0d errors",errors);
  $finish;
 end
 initial begin #200000;$fatal(1,"TIMEOUT");end
endmodule
