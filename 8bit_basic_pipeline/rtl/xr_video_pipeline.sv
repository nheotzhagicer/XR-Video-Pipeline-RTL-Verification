module xr_video_pipeline (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       valid_in,
    input  wire       eye_in,
    input  wire [7:0] pixel_in,

    output reg        valid_out,
    output reg        eye_out,
    output reg [7:0]  pixel_out
);

    reg       valid_stage1;
    reg       eye_stage1;
    reg [7:0] pixel_stage1;

    // Stage 1: Capture incoming pixel
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_stage1 <= 0;
            eye_stage1   <= 0;
            pixel_stage1 <= 0;
        end else begin
            valid_stage1 <= valid_in;
            eye_stage1   <= eye_in;
            pixel_stage1 <= pixel_in;
        end
    end

    // Stage 2: Brightness processing
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_out <= 0;
            eye_out   <= 0;
            pixel_out <= 0;
        end else begin
            valid_out <= valid_stage1;
            eye_out   <= eye_stage1;

            if (pixel_stage1 > 235)
                pixel_out <= 255;
            else
                pixel_out <= pixel_stage1 + 8'd20;
        end
    end

endmodule