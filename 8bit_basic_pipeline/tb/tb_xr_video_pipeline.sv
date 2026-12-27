`timescale 1ns/1ps

module tb_xr_video_pipeline;

    reg clk = 0;
    reg rst_n = 0;

    reg valid_in = 0;
    reg eye_in = 0;
    reg [7:0] pixel_in = 0;

    wire valid_out;
    wire eye_out;
    wire [7:0] pixel_out;

    integer errors = 0;
    integer checks = 0;

    reg [7:0] expected_pixel;
    reg expected_eye;

    xr_video_pipeline dut (
        .clk(clk),
        .rst_n(rst_n),
        .valid_in(valid_in),
        .eye_in(eye_in),
        .pixel_in(pixel_in),
        .valid_out(valid_out),
        .eye_out(eye_out),
        .pixel_out(pixel_out)
    );

    always #5 clk = ~clk;

    task send_pixel;
        input eye;
        input [7:0] pixel;
        begin
            @(negedge clk);
            eye_in = eye;
            pixel_in = pixel;
            valid_in = 1;

            if (pixel > 235)
                expected_pixel = 255;
            else
                expected_pixel = pixel + 8'd20;

            expected_eye = eye;

            @(posedge clk);
            #1;

            @(posedge clk);
            #1;

            checks = checks + 1;

            if (valid_out !== 1'b1 ||
                eye_out !== expected_eye ||
                pixel_out !== expected_pixel) begin

                $display("FAIL: eye=%b input=%d output=%d expected=%d",
                         eye, pixel, pixel_out, expected_pixel);
                errors = errors + 1;
            end else begin
                $display("PASS: eye=%b input=%d output=%d",
                         eye, pixel, pixel_out);
            end

            @(negedge clk);
            valid_in = 0;
        end
    endtask

    initial begin
        $dumpfile("sim/xr_video.vcd");
        $dumpvars(0, tb_xr_video_pipeline);

        repeat (3) @(negedge clk);
        rst_n = 1;

        send_pixel(0, 8'd100);
        send_pixel(1, 8'd150);
        send_pixel(0, 8'd240);
        send_pixel(1, 8'd255);

        if (errors == 0)
            $display("TEST PASSED: %0d checks", checks);
        else
            $fatal(1, "TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule