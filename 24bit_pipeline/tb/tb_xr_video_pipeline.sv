`timescale 1ns/1ps

module tb_xr_video_pipeline;

    reg clk = 0;
    reg rst_n = 0;

    reg valid_in = 0;
    reg eye_in = 0;
    reg [23:0] pixel_in = 0;

    wire valid_out;
    wire eye_out;
    wire [23:0] pixel_out;

    integer errors = 0;
    integer checks = 0;

    reg [23:0] expected_pixel;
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

    function automatic [7:0] brighten;
        input [7:0] channel;
        begin
            if (channel > 235)
                brighten = 255;
            else
                brighten = channel + 20;
        end
    endfunction

    task send_pixel;
        input eye;
        input [23:0] pixel;
        begin
            @(negedge clk);

            eye_in = eye;
            pixel_in = pixel;
            valid_in = 1;

            expected_pixel = {
                brighten(pixel[23:16]),
                brighten(pixel[15:8]),
                brighten(pixel[7:0])
            };

            expected_eye = eye;

            @(posedge clk);
            #1;

            @(posedge clk);
            #1;

            checks = checks + 1;

            if (valid_out !== 1'b1 ||
                eye_out !== expected_eye ||
                pixel_out !== expected_pixel) begin

                $display("FAIL eye=%b input=%h output=%h expected=%h",
                         eye, pixel, pixel_out, expected_pixel);

                errors = errors + 1;
            end else begin
                $display("PASS eye=%b input=%h output=%h",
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

        send_pixel(0, 24'h6496C8);
        send_pixel(1, 24'hFF8040);
        send_pixel(0, 24'h000000);
        send_pixel(1, 24'hFFFFFF);

        if (errors == 0)
            $display("RGB888 TEST PASSED: %0d checks", checks);
        else
            $fatal(1, "RGB888 TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule