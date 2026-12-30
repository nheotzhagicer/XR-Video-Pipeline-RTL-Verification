module async_fifo #(
 parameter DATA_W=64, ADDR_W=4
)(
 input wire wclk, rclk, rst_n,
 input wire wr_en, input wire [DATA_W-1:0] din, output reg full,
 input wire rd_en, output wire [DATA_W-1:0] dout, output reg empty
);
 localparam DEPTH=(1<<ADDR_W);
 reg [DATA_W-1:0] mem[0:DEPTH-1];
 reg [ADDR_W:0] wbin,wgray,rbin,rgray;
 (* async_reg="true" *) reg [ADDR_W:0] rgray_w1,rgray_w2;
 (* async_reg="true" *) reg [ADDR_W:0] wgray_r1,wgray_r2;
 wire winc=wr_en && !full;
 wire rinc=rd_en && !empty;
 wire [ADDR_W:0] wbin_next=wbin+winc;
 wire [ADDR_W:0] rbin_next=rbin+rinc;
 wire [ADDR_W:0] wgray_next=(wbin_next>>1)^wbin_next;
 wire [ADDR_W:0] rgray_next=(rbin_next>>1)^rbin_next;
 wire full_next=(wgray_next=={~rgray_w2[ADDR_W:ADDR_W-1],rgray_w2[ADDR_W-2:0]});
 wire empty_next=(rgray_next==wgray_r2);
 assign dout=mem[rbin[ADDR_W-1:0]];
 always @(posedge wclk or negedge rst_n) begin
  if(!rst_n) begin
   wbin<=0;wgray<=0;full<=0;rgray_w1<=0;rgray_w2<=0;
  end else begin
   rgray_w1<=rgray;rgray_w2<=rgray_w1;
   wbin<=wbin_next;wgray<=wgray_next;full<=full_next;
   if(winc) mem[wbin[ADDR_W-1:0]]<=din;
  end
 end
 always @(posedge rclk or negedge rst_n) begin
  if(!rst_n) begin
   rbin<=0;rgray<=0;empty<=1;wgray_r1<=0;wgray_r2<=0;
  end else begin
   wgray_r1<=wgray;wgray_r2<=wgray_r1;
   rbin<=rbin_next;rgray<=rgray_next;empty<=empty_next;
  end
 end
endmodule
