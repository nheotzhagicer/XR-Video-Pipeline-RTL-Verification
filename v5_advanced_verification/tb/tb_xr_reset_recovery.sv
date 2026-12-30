`timescale 1ns/1ps

module tb_xr_reset_recovery;

    localparam WIDTH = 4;
    localparam HEIGHT = 3;
    localparam PIXELS = WIDTH * HEIGHT;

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

    integer errors = 0;
    integer checked = 0;
    integer phase = 0;
    integer i;

    reg [23:0] expected_left [0:PIXELS-1];
    reg [23:0] expected_right [0:PIXELS-1];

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

    task send_frame;
        input [7:0] fid;
        integer n;
        begin
            for (n = 0; n < PIXELS; n = n + 1) begin
                @(negedge left_clk);
                while (!left_ready)
                    @(negedge left_clk);

                left_valid = 1;
                left_pixel = expected_left[n];
                left_frame_id = fid;
                left_x = n % WIDTH;
                left_y = n / WIDTH;

                @(negedge left_clk);
                left_valid = 0;
            end
        end
    endtask

    task send_right_frame;
        input [7:0] fid;
        integer n;
        begin
            for (n = 0; n < PIXELS; n = n + 1) begin
                @(negedge right_clk);
                while (!right_ready)
                    @(negedge right_clk);

                right_valid = 1;
                right_pixel = expected_right[n];
                right_frame_id = fid;
                right_x = n % WIDTH;
                right_y = n / WIDTH;

                @(negedge right_clk);
                right_valid = 0;
            end
         end
    endtask

    always @(negedge pixel_clk) begin
        if (rst_n && display_enable) begin

            if (underflow || sync_error) begin
                $display("FAIL: Error flag during phase %0d", phase);
                errors = errors + 1;
            end

            if (active_video) begin
                i = y_out * WIDTH + x_out;

                if (i >= 0 && i < PIXELS) begin

                    if (left_pixel_out !== rgb(expected_left[i])) begin
                        $display("FAIL: Left pixel %0d", i);
                        errors = errors + 1;
                    end

                    if (right_pixel_out !== rgb(expected_right[i])) begin
                        $display("FAIL: Right pixel %0d", i);
                        errors = errors + 1;
                    end

                    if (frame_id_out !== phase[7:0]) begin
                        $display("FAIL: Frame ID");
                        errors = errors + 1;
                    end

                    checked = checked + 1;
                end
            end
        end
    end

    initial begin
        $dumpfile("v5_reset_recovery.vcd");
        $dumpvars(0, tb_xr_reset_recovery);

        for (i = 0; i < PIXELS; i = i + 1) begin
            expected_left[i] = $random;
            expected_right[i] = $random;
        end

        repeat (5) @(negedge pixel_clk);
        rst_n = 1;

        // Phase 0: Load initial frame.
        fork
            send_frame(8'd0);
            send_right_frame(8'd0);
        join

        repeat (10) @(negedge pixel_clk);
        display_enable = 1;

        // Interrupt display mid-frame.
        repeat (6) @(negedge pixel_clk);
        display_enable = 0;
        rst_n = 0;

        repeat (5) @(negedge pixel_clk);

        // Verify reset values.
        if (left_pixel_out !== 0 ||
            right_pixel_out !== 0 ||
            active_video !== 0 ||
            frame_done !== 0) begin

            $display("FAIL: Reset outputs");
            errors = errors + 1;
        end

        // Phase 1: Load fresh frame after reset.
        phase = 1;
        checked = 0;
        rst_n = 1;

        fork
            send_frame(8'd1);
            send_right_frame(8'd1);
        join

        repeat (10) @(negedge pixel_clk);
        display_enable = 1;

        wait (frame_done);
        @(negedge pixel_clk);

        $display("-----------------------------");
        $display("XR V5.3 RESET RECOVERY");
        $display("Pixels checked: %0d", checked);
        $display("Errors: %0d", errors);

        if (errors == 0 && checked == PIXELS)
            $display("PASS: Reset recovery verification");
        else
            $display("FAIL: Reset recovery verification");

        $display("-----------------------------");
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "FAIL: Reset recovery timeout");
    end

endmodule