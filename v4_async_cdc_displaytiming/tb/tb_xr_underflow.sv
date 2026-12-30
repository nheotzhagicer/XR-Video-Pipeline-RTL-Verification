`timescale 1ns/1ps

module tb_xr_underflow;

    reg rst_n = 0;

    reg left_clk = 0;
    reg right_clk = 0;
    reg pixel_clk = 0;

    always #5 left_clk = ~left_clk;
    always #7 right_clk = ~right_clk;
    always #3 pixel_clk = ~pixel_clk;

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

    wire left_ready;
    wire right_ready;

    reg display_enable = 0;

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

    xr_cdc_display dut (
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

    initial begin

        $dumpfile("sim/xr_underflow.vcd");
        $dumpvars(0, tb_xr_underflow);

        // Reset
        repeat (5) @(negedge pixel_clk);
        rst_n = 1;

        repeat (3) @(negedge pixel_clk);

        // Test 1: Enable display with empty FIFOs
        display_enable = 1;

        @(posedge pixel_clk);
        #1;

        if (underflow !== 1'b1) begin
            $display("FAIL: Underflow not asserted with empty FIFOs");
            errors = errors + 1;
        end else begin
            $display("PASS: Underflow asserted with empty FIFOs");
        end

        // Test 2: Disable display
        @(negedge pixel_clk);
        display_enable = 0;

        @(posedge pixel_clk);
        #1;

        if (underflow !== 1'b0) begin
            $display("FAIL: Underflow did not clear");
            errors = errors + 1;
        end else begin
            $display("PASS: Underflow cleared");
        end

        // Final result
        if (errors == 0)
            $display("V16 UNDERFLOW VERIFICATION PASS");
        else
            $fatal(1, "V16 UNDERFLOW VERIFICATION FAIL");

        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "V16 TIMEOUT");
    end

endmodule