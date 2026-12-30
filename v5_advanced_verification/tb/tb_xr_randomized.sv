`timescale 1ns/1ps

module tb_xr_randomized;

    localparam WIDTH = 4;
    localparam HEIGHT = 3;
    localparam PIXELS = WIDTH * HEIGHT;
    localparam FRAME_ID = 8'h35;

    reg rst_n = 0;

    reg left_clk = 0;
    reg right_clk = 0;
    reg pixel_clk = 0;

    always #7 left_clk = ~left_clk;
    always #11 right_clk = ~right_clk;
    always #5 pixel_clk = ~pixel_clk;

    reg left_valid = 0;
    reg right_valid = 0;

    reg [23:0] left_pixel = 0;
    reg [23:0] right_pixel = 0;

    reg [7:0] left_frame_id = FRAME_ID;
    reg [7:0] right_frame_id = FRAME_ID;

    reg [15:0] left_x = 0;
    reg [15:0] left_y = 0;
    reg [15:0] right_x = 0;
    reg [15:0] right_y = 0;

    reg display_enable = 0;

    wire left_ready;
    wire right_ready;

    wire [23:0] left_pixel_out;
    wire [23:0] right_pixel_out;

    wire [7:0] frame_id_out;
    wire [15:0] x_out;
    wire [15:0] y_out;

    wire active_video;
    wire hsync;
    wire vsync;
    wire underflow;
    wire sync_error;
    wire frame_done;

    reg [23:0] expected_left [0:PIXELS-1];
    reg [23:0] expected_right [0:PIXELS-1];

    integer errors = 0;
    integer checked = 0;
    integer i;
    integer index;
    integer cycles = 0;

    reg finished = 0;

    xr_cdc_display #(
        .WIDTH(WIDTH),
        .HEIGHT(HEIGHT),
        .FIFO_AW(4)
    ) dut (
        .rst_n(rst_n),

        .left_clk(left_clk),
        .right_clk(right_clk),
        .pixel_clk(pixel_clk),

        .left_valid(left_valid),
        .right_valid(right_valid),

        .left_pixel(left_pixel),
        .right_pixel(right_pixel),

        .left_frame_id(left_frame_id),
        .right_frame_id(right_frame_id),

        .left_x(left_x),
        .left_y(left_y),
        .right_x(right_x),
        .right_y(right_y),

        .left_ready(left_ready),
        .right_ready(right_ready),

        .display_enable(display_enable),

        .left_pixel_out(left_pixel_out),
        .right_pixel_out(right_pixel_out),

        .frame_id_out(frame_id_out),

        .x_out(x_out),
        .y_out(y_out),

        .active_video(active_video),
        .hsync(hsync),
        .vsync(vsync),

        .underflow(underflow),
        .sync_error(sync_error),
        .frame_done(frame_done)
    );

    function [7:0] brighten;
        input [7:0] c;
        begin
            brighten = (c > 235) ? 255 : c + 8'd20;
        end
    endfunction

    function [23:0] expected_rgb;
        input [23:0] p;
        begin
            expected_rgb = {
                brighten(p[23:16]),
                brighten(p[15:8]),
                brighten(p[7:0])
            };
        end
    endfunction

    // Send left-eye pixels with randomized gaps.
    task send_left;
        integer n;
        integer gap;
        begin
            for (n = 0; n < PIXELS; n = n + 1) begin

                gap = $unsigned($random) % 4;
                repeat (gap) @(negedge left_clk);

                @(negedge left_clk);

                while (!left_ready)
                    @(negedge left_clk);

                left_valid = 1;
                left_pixel = expected_left[n];

                left_x = n % WIDTH;
                left_y = n / WIDTH;

                @(negedge left_clk);
                left_valid = 0;
            end
        end
    endtask

    // Send right-eye pixels independently.
    task send_right;
        integer n;
        integer gap;
        begin
            for (n = 0; n < PIXELS; n = n + 1) begin

                gap = $unsigned($random) % 5;
                repeat (gap) @(negedge right_clk);

                @(negedge right_clk);

                while (!right_ready)
                    @(negedge right_clk);

                right_valid = 1;
                right_pixel = expected_right[n];

                right_x = n % WIDTH;
                right_y = n / WIDTH;

                @(negedge right_clk);
                right_valid = 0;
            end
        end
    endtask

    // Scoreboard: check every valid stereo output.
    always @(negedge pixel_clk) begin

        if (rst_n && display_enable && !finished) begin

            cycles = cycles + 1;

            if (underflow) begin
                $display("FAIL: FIFO underflow");
                errors = errors + 1;
            end

            if (sync_error) begin
                $display("FAIL: Stereo synchronization");
                errors = errors + 1;
            end

            if (active_video) begin

                index = y_out * WIDTH + x_out;

                if (index < 0 || index >= PIXELS) begin
                    $display("FAIL: Invalid coordinate");
                    errors = errors + 1;
                end
                else begin

                    if (left_pixel_out !==
                        expected_rgb(expected_left[index])) begin

                        $display("FAIL LEFT pixel %0d", index);
                        errors = errors + 1;
                    end

                    if (right_pixel_out !==
                        expected_rgb(expected_right[index])) begin

                        $display("FAIL RIGHT pixel %0d", index);
                        errors = errors + 1;
                    end

                    if (frame_id_out !== FRAME_ID) begin
                        $display("FAIL: Frame ID");
                        errors = errors + 1;
                    end

                    if (index !== checked) begin
                        $display(
                            "FAIL: Pixel order expected=%0d actual=%0d",
                            checked, index
                        );
                        errors = errors + 1;
                    end

                    checked = checked + 1;

                end
            end

            if (frame_done) begin
                finished = 1;

                if (checked != PIXELS) begin
                    $display(
                        "FAIL: Expected %0d pixels, checked %0d",
                        PIXELS, checked
                    );
                    errors = errors + 1;
                end

                $display("-----------------------------");
                $display("XR V5 RANDOMIZED VERIFICATION");
                $display("Pixels checked: %0d", checked);
                $display("Raster clocks: %0d", cycles);
                $display("Errors: %0d", errors);

                if (errors == 0)
                    $display("PASS: Randomized stereo verification");
                else
                    $display("FAIL: Randomized stereo verification");

                $display("-----------------------------");

                $finish;
            end
        end
    end

    initial begin

        $dumpfile("v5_randomized.vcd");
        $dumpvars(0, tb_xr_randomized);

        // Generate reproducible expected pixel data.
        for (i = 0; i < PIXELS; i = i + 1) begin
            expected_left[i] = $random;
            expected_right[i] = $random;
        end

        repeat (5) @(negedge pixel_clk);
        rst_n = 1;

        // Fill both FIFOs before starting the display.
        // This avoids intentional underflow during this test.
        fork
            send_left();
            send_right();
        join

        // Allow FIFO pointers to synchronize.
        repeat (10) @(negedge pixel_clk);

        display_enable = 1;

        wait (finished);

    end

    // Simulation watchdog.
    initial begin
        #100000;

        $display("FAIL: Simulation timeout");
        $fatal(1, "Verification did not complete");
    end

endmodule