`timescale 1ns/1ps

module tb_xr_streaming_stress;

    localparam WIDTH = 4;
    localparam HEIGHT = 3;
    localparam PIXELS = WIDTH * HEIGHT;
    localparam FRAMES = 3;
    localparam TOTAL = PIXELS * FRAMES;
    localparam FIFO_AW = 6;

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
    reg [7:0] left_frame_id = 0;
    reg [7:0] right_frame_id = 0;
    reg [15:0] left_x = 0;
    reg [15:0] left_y = 0;
    reg [15:0] right_x = 0;
    reg [15:0] right_y = 0;
    reg display_enable = 0;

    wire left_ready, right_ready;
    wire [23:0] left_pixel_out, right_pixel_out;
    wire [7:0] frame_id_out;
    wire [15:0] x_out, y_out;
    wire active_video, hsync, vsync;
    wire underflow, sync_error, frame_done;

    reg [23:0] expected_left [0:TOTAL-1];
    reg [23:0] expected_right [0:TOTAL-1];

    integer errors = 0;
    integer checked = 0;
    integer frames_done = 0;
    integer i;
    integer idx;
    integer expected_index;
    integer left_sent = 0;
    integer right_sent = 0;
    reg finished = 0;

    xr_cdc_display #(
        .WIDTH(WIDTH),
        .HEIGHT(HEIGHT),
        .FIFO_AW(FIFO_AW)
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

    function [7:0] bright;
        input [7:0] c;
        begin
            bright = (c > 235) ? 255 : c + 8'd20;
        end
    endfunction

    function [23:0] rgb;
        input [23:0] p;
        begin
            rgb = {
                bright(p[23:16]),
                bright(p[15:8]),
                bright(p[7:0])
            };
        end
    endfunction

    task send_left;
        integer n;
        integer gap;
        begin
            for (n = 0; n < TOTAL; n = n + 1) begin
                gap = $unsigned($random) % 3;
                repeat (gap) @(negedge left_clk);

                @(negedge left_clk);
                while (!left_ready)
                    @(negedge left_clk);

                left_valid = 1;
                left_pixel = expected_left[n];
                left_frame_id = n / PIXELS;
                left_x = (n % PIXELS) % WIDTH;
                left_y = (n % PIXELS) / WIDTH;

                @(negedge left_clk);
                left_valid = 0;
                left_sent = left_sent + 1;
            end
        end
    endtask

    task send_right;
        integer n;
        integer gap;
        begin
            for (n = 0; n < TOTAL; n = n + 1) begin
                gap = $unsigned($random) % 4;
                repeat (gap) @(negedge right_clk);

                @(negedge right_clk);
                while (!right_ready)
                    @(negedge right_clk);

                right_valid = 1;
                right_pixel = expected_right[n];
                right_frame_id = n / PIXELS;
                right_x = (n % PIXELS) % WIDTH;
                right_y = (n % PIXELS) / WIDTH;

                @(negedge right_clk);
                right_valid = 0;
                right_sent = right_sent + 1;
            end
        end
    endtask

    always @(negedge pixel_clk) begin
        if (rst_n && display_enable && !finished) begin

            if (underflow) begin
                $display("FAIL: Underflow at frame %0d", frames_done);
                errors = errors + 1;
            end

            if (sync_error) begin
                $display("FAIL: Sync error at frame %0d", frames_done);
                errors = errors + 1;
            end

            if (active_video) begin
                idx = y_out * WIDTH + x_out;
                expected_index = frames_done * PIXELS + idx;

                if (idx < 0 || idx >= PIXELS ||
                    expected_index >= TOTAL) begin
                    $display("FAIL: Invalid output coordinate");
                    errors = errors + 1;
                end
                else begin
                    if (left_pixel_out !== rgb(expected_left[expected_index])) begin
                        $display("FAIL: Left pixel %0d", expected_index);
                        errors = errors + 1;
                    end

                    if (right_pixel_out !== rgb(expected_right[expected_index])) begin
                        $display("FAIL: Right pixel %0d", expected_index);
                        errors = errors + 1;
                    end

                    if (frame_id_out !== frames_done[7:0]) begin
                        $display("FAIL: Frame ID at pixel %0d", expected_index);
                        errors = errors + 1;
                    end

                    if (expected_index !== checked) begin
                        $display("FAIL: Pixel order expected=%0d actual=%0d",
                                 checked, expected_index);
                        errors = errors + 1;
                    end

                    checked = checked + 1;
                end
            end

            if (frame_done) begin
                frames_done = frames_done + 1;
                $display("Frame %0d completed, pixels checked=%0d",
                         frames_done, checked);

                if (frames_done == FRAMES) begin
                    finished = 1;

                    if (checked != TOTAL) begin
                        $display("FAIL: Expected %0d pixels, checked %0d",
                                 TOTAL, checked);
                        errors = errors + 1;
                    end

                    $display("-----------------------------");
                    $display("XR V5.2 STREAMING STRESS");
                    $display("Frames: %0d", frames_done);
                    $display("Left pixels sent: %0d", left_sent);
                    $display("Right pixels sent: %0d", right_sent);
                    $display("Pixels checked: %0d", checked);
                    $display("Errors: %0d", errors);

                    if (errors == 0)
                        $display("PASS: Multi-frame streaming verification");
                    else
                        $display("FAIL: Multi-frame streaming verification");

                    $display("-----------------------------");
                    $finish;
                end
            end
        end
    end

    initial begin
        $dumpfile("v5_streaming_stress.vcd");
        $dumpvars(0, tb_xr_streaming_stress);

        for (i = 0; i < TOTAL; i = i + 1) begin
            expected_left[i] = $random;
            expected_right[i] = $random;
        end

        repeat (5) @(negedge pixel_clk);
        rst_n = 1;

        fork
            send_left();
            send_right();
        join

        repeat (10) @(negedge pixel_clk);
        display_enable = 1;

        // Allow initial FIFO prefill before enabling raster.
        repeat (30) @(negedge pixel_clk);
        display_enable = 1;
    end

    initial begin
        #200000;
        $fatal(1, "FAIL: Streaming stress timeout");
    end

endmodule