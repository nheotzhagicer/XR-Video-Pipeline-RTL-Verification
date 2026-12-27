module xr_video_pipeline #(
    parameter WIDTH=4, HEIGHT=3
)(
    input wire clk, rst_n,
    input wire left_valid, right_valid,
    input wire [23:0] left_pixel, right_pixel,
    input wire left_frame_start, right_frame_start,
    input wire left_line_start, right_line_start,
    input wire [15:0] left_x, left_y, right_x, right_y,
    output wire left_ready, right_ready,
    output reg [23:0] left_pixel_out, right_pixel_out,
    output reg valid_out, frame_start_out, line_start_out,
    output reg [15:0] x_out, y_out,
    output reg sync_error,
    output reg stereo_frame_done
);
    localparam N=WIDTH*HEIGHT;
    reg [23:0] lmem [0:N-1];
    reg [23:0] rmem [0:N-1];
    integer lc, rc, out_idx;
    reg lfull, rfull, emitting;
    assign left_ready = !lfull && !emitting;
    assign right_ready = !rfull && !emitting;

    function [7:0] bright;
        input [7:0] c;
        begin
            if (c > 8'd235) bright=8'd255;
            else bright=c+8'd20;
        end
    endfunction
    function [23:0] rgb_bright;
        input [23:0] p;
        begin
            rgb_bright={bright(p[23:16]),bright(p[15:8]),bright(p[7:0])};
        end
    endfunction

    // Coordinates must arrive in raster order independently for each eye.
    // Invalid accepted samples raise a one-cycle error pulse and are ignored.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lc<=0; rc<=0; out_idx<=0;
            lfull<=0; rfull<=0; emitting<=0;
            left_pixel_out<=0; right_pixel_out<=0;
            valid_out<=0; frame_start_out<=0; line_start_out<=0;
            x_out<=0; y_out<=0; sync_error<=0; stereo_frame_done<=0;
        end else begin
            valid_out<=0;
            frame_start_out<=0;
            line_start_out<=0;
            sync_error<=0;
            stereo_frame_done<=0;

            if (left_valid && left_ready) begin
                if (left_x == (lc % WIDTH) && left_y == (lc / WIDTH) &&
                    left_frame_start == (lc == 0) &&
                    left_line_start == ((lc % WIDTH) == 0)) begin
                    lmem[lc] <= left_pixel;
                    if (lc == N-1) begin lfull<=1; lc<=0; end
                    else lc<=lc+1;
                end else sync_error<=1;
            end
            if (right_valid && right_ready) begin
                if (right_x == (rc % WIDTH) && right_y == (rc / WIDTH) &&
                    right_frame_start == (rc == 0) &&
                    right_line_start == ((rc % WIDTH) == 0)) begin
                    rmem[rc] <= right_pixel;
                    if (rc == N-1) begin rfull<=1; rc<=0; end
                    else rc<=rc+1;
                end else sync_error<=1;
            end
            if (!emitting && lfull && rfull) begin
                emitting<=1;
                out_idx<=0;
            end else if (emitting) begin
                valid_out<=1;
                left_pixel_out<=rgb_bright(lmem[out_idx]);
                right_pixel_out<=rgb_bright(rmem[out_idx]);
                x_out<=out_idx % WIDTH;
                y_out<=out_idx / WIDTH;
                frame_start_out<=(out_idx == 0);
                line_start_out<=((out_idx % WIDTH) == 0);
                if (out_idx == N-1) begin
                    emitting<=0;
                    lfull<=0; rfull<=0;
                    out_idx<=0;
                    stereo_frame_done<=1;
                end else out_idx<=out_idx+1;
            end
        end
    end
endmodule
