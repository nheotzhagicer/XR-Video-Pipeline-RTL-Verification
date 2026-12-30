`timescale 1ns/1ps

module tb_xr_ready_integration;

    localparam WIDTH = 4;
    localparam HEIGHT = 3;
    localparam FIFO_AW = 2;
    localparam DEPTH = 1 << FIFO_AW;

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

    reg [7:0] left_frame_id = 8'h42;
    reg [7:0] right_frame_id = 8'h42;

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
    integer i;

    reg saw_left_full = 0;
    reg saw_right_full = 0;
    reg saw_left_ready_recover = 0;
    reg saw_right_ready_recover = 0;
    reg monitoring = 0;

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
        begin
            for (n = 0; n < DEPTH; n = n + 1) begin
                @(negedge left_clk);

                while (!left_ready)
                    @(negedge left_clk);

                left_valid = 1;
                left_pixel = 24'h102030 + n;
                left_x = n;
                left_y = 0;

                @(negedge left_clk);
                left_valid = 0;
            end
        end
    endtask

    task send_right;
        integer n;
        begin
            for (n = 0; n < DEPTH; n = n + 1) begin
                @(negedge right_clk);

                while (!right_ready)
                    @(negedge right_clk);

                right_valid = 1;
                right_pixel = 24'h405060 + n;
                right_x = n;
                right_y = 0;

                @(negedge right_clk);
                right_valid = 0;
            end
        end
    endtask

    // Check output after sequential updates settle.
    always @(negedge pixel_clk) begin
        if (rst_n && monitoring) begin

            if (!left_ready)
                saw_left_full = 1;

            if (!right_ready)
                saw_right_full = 1;

            if (saw_left_full && left_ready)
                saw_left_ready_recover = 1;

            if (saw_right_full && right_ready)
                saw_right_ready_recover = 1;

            if (active_video) begin

                if (checked >= DEPTH) begin
                    $display("FAIL: Unexpected extra output");
                    errors = errors + 1;
                end
                else begin

                    if (x_out !== checked || y_out !== 0) begin
                        $display("FAIL: Coordinate mismatch");
                        errors = errors + 1;
                    end

                    if (left_pixel_out !==
                        rgb(24'h102030 + checked)) begin
                        $display("FAIL: Left pixel %0d", checked);
                        errors = errors + 1;
                    end

                    if (right_pixel_out !==
                        rgb(24'h405060 + checked)) begin
                        $display("FAIL: Right pixel %0d", checked);
                        errors = errors + 1;
                    end

                    if (frame_id_out !== 8'h42) begin
                        $display("FAIL: Frame ID mismatch");
                        errors = errors + 1;
                    end

                    checked = checked + 1;
                end
            end

            if (sync_error) begin
                $display("FAIL: Stereo synchronization error");
                errors = errors + 1;
            end
        end
    end

    initial begin

        $dumpfile("v5_ready_integration.vcd");
        $dumpvars(0, tb_xr_ready_integration);

        repeat (5) @(negedge pixel_clk);
        rst_n = 1;

        // Fill both FIFOs while display is disabled.
        fork
            send_left();
            send_right();
        join

        repeat (5) @(negedge pixel_clk);

        if (!left_ready)
            saw_left_full = 1;
        else begin
            $display("FAIL: Left ready remained high");
            errors = errors + 1;
        end

        if (!right_ready)
            saw_right_full = 1;
        else begin
            $display("FAIL: Right ready remained high");
            errors = errors + 1;
        end

        monitoring = 1;
        display_enable = 1;

        // Observe the first active line and FIFO recovery.
        repeat (15) @(negedge pixel_clk);

        monitoring = 0;
        display_enable = 0;

        if (checked != DEPTH) begin
            $display("FAIL: Expected %0d pixels, received %0d",
                     DEPTH, checked);
            errors = errors + 1;
        end

        if (!saw_left_ready_recover) begin
            $display("FAIL: Left ready did not recover");
            errors = errors + 1;
        end

        if (!saw_right_ready_recover) begin
            $display("FAIL: Right ready did not recover");
            errors = errors + 1;
        end

        $display("-----------------------------");
        $display("XR V5.5 READY INTEGRATION");
        $display("FIFO depth: %0d", DEPTH);
        $display("Pixels checked: %0d", checked);
        $display("Left full observed: %0d", saw_left_full);
        $display("Right full observed: %0d", saw_right_full);
        $display("Left ready recovered: %0d",
                 saw_left_ready_recover);
        $display("Right ready recovered: %0d",
                 saw_right_ready_recover);
        $display("Errors: %0d", errors);

        if (errors == 0 &&
            checked == DEPTH &&
            saw_left_full &&
            saw_right_full &&
            saw_left_ready_recover &&
            saw_right_ready_recover)
            $display("PASS: Integration backpressure");
        else
            $display("FAIL: Integration backpressure");

        $display("-----------------------------");

        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "FAIL: Integration timeout");
    end

endmodule