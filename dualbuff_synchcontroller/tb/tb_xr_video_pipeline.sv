`timescale 1ns/1ps
module tb_xr_video_pipeline;
    localparam W=4, H=3, N=W*H;
    reg clk=0, rst_n=0;
    always #5 clk=~clk;
    reg left_valid=0, right_valid=0;
    reg [23:0] left_pixel=0, right_pixel=0;
    reg left_frame_start=0, right_frame_start=0;
    reg left_line_start=0, right_line_start=0;
    reg [15:0] left_x=0,left_y=0,right_x=0,right_y=0;
    wire left_ready,right_ready;
    wire [23:0] left_pixel_out,right_pixel_out;
    wire valid_out,frame_start_out,line_start_out,sync_error,stereo_frame_done;
    wire [15:0] x_out,y_out;
    integer errors=0, seen=0, done_count=0, error_count=0;
    integer i;
    xr_video_pipeline #(.WIDTH(W),.HEIGHT(H)) dut (.*);

    function [7:0] bright;
        input [7:0] c;
        begin if(c>235) bright=255; else bright=c+20; end
    endfunction
    function [23:0] rgb_bright;
        input [23:0] p;
        begin rgb_bright={bright(p[23:16]),bright(p[15:8]),bright(p[7:0])}; end
    endfunction
    function [23:0] lpattern;
        input integer n;
        begin lpattern={8'(100+n),8'd150,8'd240}; end
    endfunction
    function [23:0] rpattern;
        input integer n;
        begin rpattern={8'd255,8'(n),8'd50}; end
    endfunction

    // Drive on falling edges to avoid clock-edge races.
    task send_left;
        input integer n;
        begin
            @(negedge clk);
            if (!left_ready) $fatal(1,"Left buffer unexpectedly busy");
            left_valid=1; left_pixel=lpattern(n);
            left_x=n%W; left_y=n/W;
            left_frame_start=(n==0); left_line_start=(n%W==0);
            @(negedge clk); left_valid=0;
        end
    endtask
    task send_right;
        input integer n;
        begin
            @(negedge clk);
            if (!right_ready) $fatal(1,"Right buffer unexpectedly busy");
            right_valid=1; right_pixel=rpattern(n);
            right_x=n%W; right_y=n/W;
            right_frame_start=(n==0); right_line_start=(n%W==0);
            @(negedge clk); right_valid=0;
        end
    endtask

    always @(posedge clk) begin
        #1;
        if (rst_n) begin
            if (sync_error) error_count=error_count+1;
            if (valid_out) begin
                if (seen >= N || x_out !== (seen%W) || y_out !== (seen/W) ||
                    frame_start_out !== (seen==0) ||
                    line_start_out !== ((seen%W)==0) ||
                    left_pixel_out !== rgb_bright(lpattern(seen)) ||
                    right_pixel_out !== rgb_bright(rpattern(seen))) begin
                    $display("FAIL output index=%0d x=%0d y=%0d L=%h R=%h",seen,x_out,y_out,left_pixel_out,right_pixel_out);
                    errors=errors+1;
                end else $display("PASS pixel=%0d (%0d,%0d) L=%h R=%h",seen,x_out,y_out,left_pixel_out,right_pixel_out);
                seen=seen+1;
            end
            if (stereo_frame_done) done_count=done_count+1;
        end
    end

    initial begin
        $dumpfile("sim/xr_video.vcd");
        $dumpvars(0,tb_xr_video_pipeline);
        repeat(3) @(negedge clk);
        rst_n=1;
        // Left eye arrives completely before right eye starts.
        for (i=0;i<N;i=i+1) send_left(i);
        repeat(3) @(negedge clk);
        if (seen!=0 || left_ready!==0 || right_ready!==1) begin
            $display("FAIL: premature output or buffer state"); errors=errors+1;
        end
        // Deliberate bad right-eye coordinate: should be rejected.
        @(negedge clk);
        right_valid=1; right_pixel=24'h123456;
        right_x=3; right_y=0; right_frame_start=0; right_line_start=0;
        @(negedge clk); right_valid=0;
        for (i=0;i<N;i=i+1) send_right(i);
        repeat(N+5) @(negedge clk);
        if (seen!=N || done_count!=1 || error_count!=1 ||
            left_ready!==1 || right_ready!==1) begin
            $display("FAIL totals: pixels=%0d done=%0d errors_seen=%0d",seen,done_count,error_count);
            errors=errors+1;
        end
        if(errors==0) $display("STEREO BUFFER VERIFICATION PASSED: %0d pixels, %0d detected bad sample",seen,error_count);
        else $fatal(1,"STEREO BUFFER VERIFICATION FAILED: %0d errors",errors);
        $finish;
    end
    initial begin #100000; $fatal(1,"Simulation timeout"); end
endmodule
