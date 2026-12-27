module xr_video_pipeline #(
 parameter WIDTH=4, HEIGHT=3, FRAME_ID_BITS=8
)(
 input wire clk, rst_n,
 input wire left_valid, right_valid,
 input wire [23:0] left_pixel, right_pixel,
 input wire [FRAME_ID_BITS-1:0] left_frame_id, right_frame_id,
 input wire [15:0] left_x,left_y,right_x,right_y,
 input wire left_frame_start,left_line_start,right_frame_start,right_line_start,
 output wire left_ready,right_ready,
 input wire output_ready,
 output reg valid_out,
 output reg [23:0] left_pixel_out,right_pixel_out,
 output reg [FRAME_ID_BITS-1:0] frame_id_out,
 output reg [15:0] x_out,y_out,
 output reg frame_start_out,line_start_out,
 output reg hsync,vsync,active_video,
 output reg stereo_frame_done,
 output reg sync_error
);
 localparam N=WIDTH*HEIGHT;
 reg [23:0] lm0[0:N-1],lm1[0:N-1],rm0[0:N-1],rm1[0:N-1];
 reg [FRAME_ID_BITS-1:0] lid0,lid1,rid0,rid1;
 reg [1:0] ls,rs; // bit 0/1: occupied buffer
 reg lw,rw; // preferred write buffer
 integer lc,rc,oi;
 reg playing,lb,rb;
 reg [FRAME_ID_BITS-1:0] playing_id;
 wire lsel = (!ls[lw]) ? lw : (!ls[!lw]) ? !lw : lw;
 wire rsel = (!rs[rw]) ? rw : (!rs[!rw]) ? !rw : rw;
 assign left_ready = !ls[lsel];
 assign right_ready = !rs[rsel];
 function [7:0] bright;
  input [7:0] c;
  begin bright=(c>235)?255:c+8'd20; end
 endfunction
 function [23:0] process_rgb;
  input [23:0] p;
  begin process_rgb={bright(p[23:16]),bright(p[15:8]),bright(p[7:0])}; end
 endfunction
 // A complete frame can only be matched against an equal frame ID.
 reg found;
 reg match_l,match_r;
 reg [FRAME_ID_BITS-1:0] match_id;
 always @* begin
  found=0; match_l=0; match_r=0; match_id=0;
  if(ls[0] && rs[0] && lid0==rid0) begin found=1; match_l=0; match_r=0; match_id=lid0; end
  else if(ls[0] && rs[1] && lid0==rid1) begin found=1; match_l=0; match_r=1; match_id=lid0; end
  else if(ls[1] && rs[0] && lid1==rid0) begin found=1; match_l=1; match_r=0; match_id=lid1; end
  else if(ls[1] && rs[1] && lid1==rid1) begin found=1; match_l=1; match_r=1; match_id=lid1; end
 end
 // One synchronous clock. Input writes and output reads may overlap on different banks.
 // During play, occupied banks remain reserved until final output handshake.
 always @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin
   ls<=0;rs<=0;lw<=0;rw<=0;lc<=0;rc<=0;oi<=0;
   lid0<=0;lid1<=0;rid0<=0;rid1<=0;
   playing<=0;lb<=0;rb<=0;playing_id<=0;
   valid_out<=0;left_pixel_out<=0;right_pixel_out<=0;
   frame_id_out<=0;x_out<=0;y_out<=0;
   frame_start_out<=0;line_start_out<=0;
   hsync<=0;vsync<=0;active_video<=0;
   stereo_frame_done<=0;sync_error<=0;
  end else begin
   sync_error<=0;stereo_frame_done<=0;
   if(left_valid && left_ready) begin
    if(left_x != (lc%WIDTH) || left_y != (lc/WIDTH) ||
       left_frame_start != (lc==0) || left_line_start != ((lc%WIDTH)==0) ||
       (lc!=0 && left_frame_id != (lsel ? lid1:lid0))) sync_error<=1;
    else begin
     if(lsel) lm1[lc]<=left_pixel; else lm0[lc]<=left_pixel;
     if(lc==0) begin if(lsel) lid1<=left_frame_id; else lid0<=left_frame_id; end
     if(lc==N-1) begin ls[lsel]<=1;lw<=!lsel;lc<=0; end
     else begin lc<=lc+1;lw<=lsel; end
    end
   end
   if(right_valid && right_ready) begin
    if(right_x != (rc%WIDTH) || right_y != (rc/WIDTH) ||
       right_frame_start != (rc==0) || right_line_start != ((rc%WIDTH)==0) ||
       (rc!=0 && right_frame_id != (rsel ? rid1:rid0))) sync_error<=1;
    else begin
     if(rsel) rm1[rc]<=right_pixel; else rm0[rc]<=right_pixel;
     if(rc==0) begin if(rsel) rid1<=right_frame_id; else rid0<=right_frame_id; end
     if(rc==N-1) begin rs[rsel]<=1;rw<=!rsel;rc<=0; end
     else begin rc<=rc+1;rw<=rsel; end
    end
   end
   if(!playing) begin
    valid_out<=0;active_video<=0;hsync<=0;vsync<=0;
    frame_start_out<=0;line_start_out<=0;
    if(found) begin playing<=1;lb<=match_l;rb<=match_r;playing_id<=match_id;oi<=0; end
   end else begin
    // Registered output is stable while output_ready=0.
    // Advance to the next pixel only when the current pixel is consumed.
    if(!valid_out || output_ready) begin
     if(valid_out && oi==N) begin
      playing<=0;valid_out<=0;active_video<=0;hsync<=0;vsync<=0;
      ls[lb]<=0;rs[rb]<=0;stereo_frame_done<=1;
     end else if(oi<N) begin
      valid_out<=1;active_video<=1;
      left_pixel_out<=process_rgb(lb?lm1[oi]:lm0[oi]);
      right_pixel_out<=process_rgb(rb?rm1[oi]:rm0[oi]);
      frame_id_out<=playing_id;
      x_out<=oi%WIDTH;y_out<=oi/WIDTH;
      frame_start_out<=(oi==0);line_start_out<=((oi%WIDTH)==0);
      hsync<=((oi%WIDTH)==0);vsync<=(oi==0);
      oi<=oi+1;
     end
    end
   end
  end
 end
endmodule
