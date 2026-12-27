module xr_video_pipeline (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid_in,
    input  wire        eye_in,
    input  wire [23:0] pixel_in,

    output reg         valid_out,
    output reg         eye_out,
    output reg  [23:0] pixel_out
);

    reg        valid_stage1;
    reg        eye_stage1;
    reg [23:0] pixel_stage1;

    // Saturating brightness adjustment
    function automatic [7:0] brighten;
        input [7:0] channel;
        begin
            if (channel > 8'd235)
                brighten = 8'd255;
            else
                brighten = channel + 8'd20;
        end
    endfunction

    // Stage 1: Register incoming RGB pixel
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

    // Stage 2: Process RGB channels
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_out <= 0;
            eye_out   <= 0;
            pixel_out <= 0;
        end else begin
            valid_out <= valid_stage1;
            eye_out   <= eye_stage1;

            pixel_out <= {
                brighten(pixel_stage1[23:16]),
                brighten(pixel_stage1[15:8]),
                brighten(pixel_stage1[7:0])
            };
        end
    end

endmodule