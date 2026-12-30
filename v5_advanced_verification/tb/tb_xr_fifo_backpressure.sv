`timescale 1ns/1ps

module tb_xr_fifo_backpressure;

    localparam AW = 2;
    localparam DEPTH = 1 << AW;
    localparam DW = 24;

    reg wclk = 0;
    reg rclk = 0;
    reg rst_n = 0;

    always #7 wclk = ~wclk;
    always #11 rclk = ~rclk;

    reg wr_en = 0;
    reg rd_en = 0;
    reg [DW-1:0] din = 0;

    wire [DW-1:0] dout;
    wire full;
    wire empty;

    integer errors = 0;
    integer writes = 0;
    integer reads = 0;
    integer i;

    async_fifo #(
        .DATA_W(DW),
        .ADDR_W(AW)
    ) dut (
        .wclk(wclk),
        .rclk(rclk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .din(din),
        .full(full),
        .rd_en(rd_en),
        .dout(dout),
        .empty(empty)
    );

    initial begin
        $dumpfile("v5_fifo_backpressure.vcd");
        $dumpvars(0, tb_xr_fifo_backpressure);

        repeat (5) @(negedge wclk);
        rst_n = 1;

        // Fill FIFO completely.
        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge wclk);
            if (full) begin
                $display("FAIL: FIFO full too early");
                errors = errors + 1;
            end

            din = 24'h100000 + i;
            wr_en = 1;

            @(negedge wclk);
            wr_en = 0;
            writes = writes + 1;
        end

        repeat (3) @(negedge wclk);

        if (!full) begin
            $display("FAIL: FIFO did not assert full");
            errors = errors + 1;
        end

        // Attempt an additional write while full.
        @(negedge wclk);
        din = 24'hFFFFFF;
        wr_en = 1;

        @(negedge wclk);
        wr_en = 0;

        // Drain FIFO and verify ordering.
        repeat (5) @(negedge rclk);

        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge rclk);

            if (empty) begin
                $display("FAIL: FIFO empty too early");
                errors = errors + 1;
            end
            else begin
                if (dout !== (24'h100000 + i)) begin
                    $display("FAIL: Data mismatch at %0d", i);
                    errors = errors + 1;
                end

                rd_en = 1;

                @(negedge rclk);
                rd_en = 0;
                reads = reads + 1;
            end
        end

        repeat (5) @(negedge rclk);

        if (!empty) begin
            $display("FAIL: FIFO did not return to empty");
            errors = errors + 1;
        end

        $display("-----------------------------");
        $display("XR V5.4 FIFO BACKPRESSURE");
        $display("Writes: %0d", writes);
        $display("Reads: %0d", reads);
        $display("Errors: %0d", errors);

        if (errors == 0 && writes == DEPTH && reads == DEPTH)
            $display("PASS: FIFO overflow/backpressure verification");
        else
            $display("FAIL: FIFO overflow/backpressure verification");

        $display("-----------------------------");
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "FAIL: FIFO backpressure timeout");
    end

endmodule