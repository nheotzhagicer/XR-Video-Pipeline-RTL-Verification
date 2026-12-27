`timescale 1ns/1ps

module tb_xr_video_pipeline;

    localparam WIDTH = 4;
    localparam HEIGHT = 3;

    reg clk = 0;
    reg rst_n = 0;

    reg left_valid = 0;
    reg right_valid = 0;

    reg [23:0] left_pixel = 0;
    reg [23:0] right_pixel = 0;

    reg left_frame_start = 0;
    reg right_frame_start = 0;

    reg left_line_start = 0;
    reg right_line_start = 0;

    reg [15:0] left_x = 0;
    reg [15:0] left_y = 0;

    reg [15:0] right_x = 0;
    reg [15:0] right_y = 0;

    wire [23:0] left_pixel_out;
    wire [23:0] right_pixel_out;

    wire valid_out;
    wire frame_start_out;
    wire line_start_out;

    wire [15:0] x_out;
    wire [15:0] y_out;

    wire sync_error;

    integer errors = 0;
    integer checks = 0;

    integer x;
    integer y;

    xr_video_pipeline #(
        .WIDTH(WIDTH),
        .HEIGHT(HEIGHT)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),

        .left_valid(left_valid),
        .left_pixel(left_pixel),
        .left_frame_start(left_frame_start),
        .left_line_start(left_line_start),
        .left_x(left_x),
        .left_y(left_y),

        .right_valid(right_valid),
        .right_pixel(right_pixel),
        .right_frame_start(right_frame_start),
        .right_line_start(right_line_start),
        .right_x(right_x),
        .right_y(right_y),

        .left_pixel_out(left_pixel_out),
        .right_pixel_out(right_pixel_out),

        .valid_out(valid_out),

        .frame_start_out(frame_start_out),
        .line_start_out(line_start_out),

        .x_out(x_out),
        .y_out(y_out),

        .sync_error(sync_error)
    );

    always #5 clk = ~clk;

    function automatic [7:0] brighten;
        input [7:0] channel;
        begin
            if (channel > 235)
                brighten = 255;
            else
                brighten = channel + 20;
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

    // Send and verify one synchronized stereo pixel pair
    task send_stereo_pixel;
        input [15:0] px;
        input [15:0] py;
        input [23:0] lpixel;
        input [23:0] rpixel;

        reg fs;
        reg ls;

        begin

            fs = (px == 0 && py == 0);
            ls = (px == 0);

            @(negedge clk);

            left_valid = 1;
            right_valid = 1;

            left_pixel = lpixel;
            right_pixel = rpixel;

            left_x = px;
            right_x = px;

            left_y = py;
            right_y = py;

            left_frame_start = fs;
            right_frame_start = fs;

            left_line_start = ls;
            right_line_start = ls;

            // First pipeline register
            @(posedge clk);
            #1;

            if (sync_error !== 0) begin
                $display("FAIL: unexpected sync error at (%0d,%0d)",
                         px, py);
                errors = errors + 1;
            end

            // Second pipeline register
            @(posedge clk);
            #1;

            checks = checks + 1;

            if (
                valid_out !== 1'b1 ||
                left_pixel_out !== brighten_rgb(lpixel) ||
                right_pixel_out !== brighten_rgb(rpixel) ||
                x_out !== px ||
                y_out !== py ||
                frame_start_out !== fs ||
                line_start_out !== ls
            ) begin

                $display("FAIL pixel (%0d,%0d)", px, py);
                errors = errors + 1;

            end else begin

                $display(
                    "PASS (%0d,%0d) LEFT=%h RIGHT=%h FS=%b LS=%b",
                    px,
                    py,
                    left_pixel_out,
                    right_pixel_out,
                    frame_start_out,
                    line_start_out
                );

            end

            @(negedge clk);

            left_valid = 0;
            right_valid = 0;

        end
    endtask

    // Deliberately introduce a coordinate mismatch
    task test_sync_error;
        begin

            @(negedge clk);

            left_valid = 1;
            right_valid = 1;

            left_x = 1;
            right_x = 2;

            left_y = 0;
            right_y = 0;

            left_frame_start = 0;
            right_frame_start = 0;

            left_line_start = 0;
            right_line_start = 0;

            @(posedge clk);
            #1;

            checks = checks + 1;

            if (sync_error !== 1'b1) begin
                $display("FAIL: sync error not detected");
                errors = errors + 1;
            end else begin
                $display("PASS: synchronization error detected");
            end

            @(posedge clk);
            #1;

            checks = checks + 1;

            if (valid_out !== 1'b0) begin
                $display("FAIL: mismatched pixel was accepted");
                errors = errors + 1;
            end else begin
                $display("PASS: mismatched pixel rejected");
            end

            @(negedge clk);

            left_valid = 0;
            right_valid = 0;

        end
    endtask

    initial begin

        $dumpfile("sim/xr_video.vcd");
        $dumpvars(0, tb_xr_video_pipeline);

        repeat (3) @(negedge clk);
        rst_n = 1;

        $display("Starting stereo frame verification");

        // Generate one 4x3 stereo frame
        for (y = 0; y < HEIGHT; y = y + 1) begin

            for (x = 0; x < WIDTH; x = x + 1) begin

                send_stereo_pixel(
                    x,
                    y,
                    {8'd100, 8'd150, 8'd200},
                    {8'd200, 8'd100, 8'd50}
                );

            end

        end

        // Test synchronization failure
        test_sync_error();

        if (errors == 0)
            $display("STEREO VERIFICATION PASSED: %0d checks",
                     checks);
        else
            $fatal(1,
                   "STEREO VERIFICATION FAILED: %0d errors",
                   errors);

        $finish;

    end

endmodule