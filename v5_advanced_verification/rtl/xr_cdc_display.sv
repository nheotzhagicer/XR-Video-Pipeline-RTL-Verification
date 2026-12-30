module xr_cdc_display #(
 parameter WIDTH=4,HEIGHT=3,
 parameter HFP=2,HSW=2,HBP=2,
 parameter VFP=1,VSW=1,VBP=1,
 parameter FIFO_AW=4,
 parameter HS_POL=1,VS_POL=1
)(
 input wire rst_n,
 input wire left_clk,right_clk,pixel_clk,
 input wire left_valid,right_valid,
 input wire [23:0] left_pixel,right_pixel,
 input wire [7:0] left_frame_id,right_frame_id,
 input wire [15:0] left_x,left_y,right_x,right_y,
 output wire left_ready,right_ready,
 input wire display_enable,
 output reg [23:0] left_pixel_out,right_pixel_out,
 output reg [7:0] frame_id_out,
 output reg [15:0] x_out,y_out,
 output reg active_video,hsync,vsync,
 output reg underflow,sync_error,
 output reg frame_done
);
 localparam HT=WIDTH+HFP+HSW+HBP;
 localparam VT=HEIGHT+VFP+VSW+VBP;
 localparam DW=64; // 8 frame ID + 16 x + 16 y + 24 RGB
 wire [DW-1:0] ldata,rdata;
 wire lfull,rfull,lempty,rempty;
 wire [DW-1:0] lin={left_frame_id,left_x,left_y,left_pixel};
 wire [DW-1:0] rin={right_frame_id,right_x,right_y,right_pixel};
 reg [15:0] hcount,vcount;
 wire active=(hcount<WIDTH && vcount<HEIGHT);
 wire [7:0] lid=ldata[63:56],rid=rdata[63:56];
 wire [15:0] lx=ldata[55:40],ly=ldata[39:24];
 wire [15:0] rx=rdata[55:40],ry=rdata[39:24];
 wire pair_match=(lid==rid && lx==rx && ly==ry && lx==hcount && ly==vcount);
 wire pop=display_enable && active && !lempty && !rempty && pair_match;
 assign left_ready=!lfull;
 assign right_ready=!rfull;
 async_fifo #(.DATA_W(DW),.ADDR_W(FIFO_AW)) lf(
  .wclk(left_clk),.rclk(pixel_clk),.rst_n(rst_n),
  .wr_en(left_valid),.din(lin),.full(lfull),
  .rd_en(pop),.dout(ldata),.empty(lempty));
 async_fifo #(.DATA_W(DW),.ADDR_W(FIFO_AW)) rf(
  .wclk(right_clk),.rclk(pixel_clk),.rst_n(rst_n),
  .wr_en(right_valid),.din(rin),.full(rfull),
  .rd_en(pop),.dout(rdata),.empty(rempty));
 function [7:0] bright;
  input [7:0] c;
  begin bright=(c>235)?255:c+8'd20;end
 endfunction
 function [23:0] rgb;
  input [23:0] p;
  begin rgb={bright(p[23:16]),bright(p[15:8]),bright(p[7:0])};end
 endfunction
 always @(posedge pixel_clk or negedge rst_n) begin
  if(!rst_n) begin
   hcount<=0;vcount<=0;
   left_pixel_out<=0;right_pixel_out<=0;frame_id_out<=0;
   x_out<=0;y_out<=0;active_video<=0;hsync<=!HS_POL;vsync<=!VS_POL;
   underflow<=0;sync_error<=0;frame_done<=0;
  end else if(!display_enable) begin
   hcount<=0;vcount<=0;
   left_pixel_out<=0;right_pixel_out<=0;frame_id_out<=0;
   x_out<=0;y_out<=0;active_video<=0;hsync<=!HS_POL;vsync<=!VS_POL;
   underflow<=0;sync_error<=0;frame_done<=0;
  end else begin
   if(hcount==HT-1) begin
    hcount<=0;
    if(vcount==VT-1) vcount<=0;
    else vcount<=vcount+1;
   end else hcount<=hcount+1;
   // Full raster: active -> front porch -> sync pulse -> back porch.
   hsync<=((hcount>=WIDTH+HFP)&&(hcount<WIDTH+HFP+HSW))?HS_POL:!HS_POL;
   vsync<=((vcount>=HEIGHT+VFP)&&(vcount<HEIGHT+VFP+VSW))?VS_POL:!VS_POL;
   x_out<=hcount;y_out<=vcount;
   frame_done<=(hcount==HT-1 && vcount==VT-1);
   active_video<=pop;
   underflow<=active && (lempty || rempty);
   sync_error<=active && !lempty && !rempty && !pair_match;
   if(pop) begin
    frame_id_out<=lid;
    left_pixel_out<=rgb(ldata[23:0]);
    right_pixel_out<=rgb(rdata[23:0]);
   end else begin
    left_pixel_out<=0;right_pixel_out<=0;
   end
  end
 end
endmodule
