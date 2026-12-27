module xr_video_pipeline #(
    parameter WIDTH  = 4,
    parameter HEIGHT = 3
)(
    input wire clk,
    input wire rst_n,

    // Left-eye video stream
    input wire        left_valid,
    input wire [23:0] left_pixel,
    input wire        left_frame_start,
    input wire        left_line_start,
    input wire [15:0] left_x,
    input wire [15:0] left_y,

    // Right-eye video stream
    input wire        right_valid,
    input wire [23:0] right_pixel,
    input wire        right_frame_start,
    input wire        right_line_start,
    input wire [15:0] right_x,
    input wire [15:0] right_y,

    // Processed video outputs
    output reg [23:0] left_pixel_out,
    output reg [23:0] right_pixel_out,

    output reg valid_out,

    // Output video metadata
    output reg frame_start_out,
    output reg line_start_out,
    output reg [15:0] x_out,
    output reg [15:0] y_out,

    // Synchronization error
    output reg sync_error
);

    // Stage 1 registers
    reg [23:0] left_stage1;
    reg [23:0] right_stage1;

    reg valid_stage1;
    reg frame_start_stage1;
    reg line_start_stage1;

    reg [15:0] x_stage1;
    reg [15:0] y_stage1;

    // Brightness processing function
    function automatic [7:0] brighten;
        input [7:0] channel;
        begin
            if (channel > 8'd235)
                brighten = 8'd255;
            else
                brighten = channel + 8'd20;
        end
    endfunction

    function automatic [23:0] brighten_rgb;
        input [23:0] pixel;
        begin
            brighten_rgb = {
                brighten(pixel[23:16]),
                brighten(pixel[15:8]),
                brighten(pixel[7:0])
            };
        end
    endfunction

    // Check stereo synchronization
    wire stereo_match;

    assign stereo_match =
        left_valid &&
        right_valid &&
        (left_frame_start == right_frame_start) &&
        (left_line_start == right_line_start) &&
        (left_x == right_x) &&
        (left_y == right_y) &&
        (left_x < WIDTH) &&
        (left_y < HEIGHT) &&
        (left_frame_start == ((left_x == 0) && (left_y == 0))) &&
        (left_line_start == (left_x == 0));

    // Stage 1: Capture synchronized stereo pixels
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            left_stage1 <= 0;
            right_stage1 <= 0;

            valid_stage1 <= 0;

            frame_start_stage1 <= 0;
            line_start_stage1 <= 0;

            x_stage1 <= 0;
            y_stage1 <= 0;

            sync_error <= 0;

        end else begin

            // Detect synchronization mismatch
            sync_error <=
                (left_valid || right_valid) &&
                !stereo_match;

            valid_stage1 <= stereo_match;

            if (stereo_match) begin

                left_stage1 <= left_pixel;
                right_stage1 <= right_pixel;

                frame_start_stage1 <= left_frame_start;
                line_start_stage1 <= left_line_start;

                x_stage1 <= left_x;
                y_stage1 <= left_y;

            end else begin

                frame_start_stage1 <= 0;
                line_start_stage1 <= 0;

            end

        end
    end

    // Stage 2: Process both RGB streams
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            left_pixel_out <= 0;
            right_pixel_out <= 0;

            valid_out <= 0;

            frame_start_out <= 0;
            line_start_out <= 0;

            x_out <= 0;
            y_out <= 0;

        end else begin

            valid_out <= valid_stage1;

            frame_start_out <=
                valid_stage1 && frame_start_stage1;

            line_start_out <=
                valid_stage1 && line_start_stage1;

            if (valid_stage1) begin

                left_pixel_out <= brighten_rgb(left_stage1);
                right_pixel_out <= brighten_rgb(right_stage1);

                x_out <= x_stage1;
                y_out <= y_stage1;

            end

        end
    end

endmodule