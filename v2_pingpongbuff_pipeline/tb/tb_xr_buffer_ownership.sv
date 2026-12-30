`timescale 1ns/1ps

module tb_xr_buffer_ownership;

    localparam W=4, H=3, N=W*H;

    reg clk=0, rst_n=0;
    always #5 clk=~clk;

    reg left_valid=0, right_valid=0;
    reg [23:0] left_pixel=0, right_pixel=0;
    reg [7:0] left_frame_id=0, right_frame_id=0;
    reg [15:0] left_x=0,left_y=0,right_x=0,right_y=0;
    reg left_frame_start=0,left_line_start=0;
    reg right_frame_start=0,right_line_start=0;

    wire left_ready,right_ready;
    reg output_ready=0;

    wire valid_out;
    wire [23:0] left_pixel_out,right_pixel_out;
    wire [7:0] frame_id_out;
    wire [15:0] x_out,y_out;
    wire frame_start_out,line_start_out;
    wire hsync,vsync,active_video;
    wire stereo_frame_done,sync_error;

    integer errors=0;
    integer i;

    xr_video_pipeline #(
        .WIDTH(W),
        .HEIGHT(H)
    ) dut(.*);

    task send_left;
        input integer frame;
        input integer n;
        begin
            @(negedge clk);
            while(!left_ready) @(negedge clk);

            left_valid=1;
            left_pixel={8'(100+n),8'd150,8'd240};
            left_frame_id=frame;
            left_x=n%W;
            left_y=n/W;
            left_frame_start=(n==0);
            left_line_start=(n%W==0);

            @(negedge clk);
            left_valid=0;
        end
    endtask

    task send_right;
        input integer frame;
        input integer n;
        begin
            @(negedge clk);
            while(!right_ready) @(negedge clk);

            right_valid=1;
            right_pixel={8'd255,8'(n),8'd50};
            right_frame_id=frame;
            right_x=n%W;
            right_y=n/W;
            right_frame_start=(n==0);
            right_line_start=(n%W==0);

            @(negedge clk);
            right_valid=0;
        end
    endtask

    initial begin

        $dumpfile("sim/xr_buffer_ownership.vcd");
        $dumpvars(0,tb_xr_buffer_ownership);

        repeat(3) @(negedge clk);
        rst_n=1;

        // Frame 1: Fill left and right bank 0.
        for(i=0;i<N;i=i+1)
            send_left(7,i);

        for(i=0;i<N;i=i+1)
            send_right(7,i);

        repeat(3) @(negedge clk);

        if(dut.ls[0] !== 1'b1 ||
           dut.rs[0] !== 1'b1) begin
            $display("FAIL: Bank 0 not occupied");
            errors=errors+1;
        end

        // Frame 2: Fill bank 1 while frame 1 is stalled.
        for(i=0;i<N;i=i+1)
            send_left(8,i);

        for(i=0;i<N;i=i+1)
            send_right(8,i);

        repeat(3) @(negedge clk);

        if(dut.ls[1] !== 1'b1 ||
           dut.rs[1] !== 1'b1) begin
            $display("FAIL: Bank 1 not occupied");
            errors=errors+1;
        end

        if(left_ready !== 0 || right_ready !== 0) begin
            $display("FAIL: Full buffers accepted new input");
            errors=errors+1;
        end

        // Release output stall.
        output_ready=1;

        repeat(2*N+15) @(negedge clk);

        if(dut.ls !== 0 || dut.rs !== 0) begin
            $display("FAIL: Buffers not released");
            errors=errors+1;
        end

        if(errors==0)
            $display("V04 BUFFER OWNERSHIP PASS");
        else
            $fatal(1,"V04 BUFFER OWNERSHIP FAIL: %0d errors",errors);

        $finish;
    end

    initial begin
        #200000;
        $fatal(1,"V04 TIMEOUT");
    end

endmodule