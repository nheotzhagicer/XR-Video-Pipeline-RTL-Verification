`timescale 1ns/1ps

module tb_fifo_stress;

    localparam DATA_W = 16;
    localparam ADDR_W = 3;
    localparam DEPTH = 1 << ADDR_W;

    reg wclk = 0;
    reg rclk = 0;
    reg rst_n = 0;

    reg wr_en = 0;
    reg rd_en = 0;
    reg [DATA_W-1:0] din = 0;

    wire [DATA_W-1:0] dout;
    wire full;
    wire empty;

    integer writes = 0;
    integer reads = 0;
    integer full_cycles = 0;
    integer empty_cycles = 0;
    integer errors = 0;

    reg [DATA_W-1:0] expected [0:4095];

    integer wr_index = 0;
    integer rd_index = 0;

    reg [DATA_W-1:0] next_data = 0;

    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    async_fifo #(
        .DATA_W(DATA_W),
        .ADDR_W(ADDR_W)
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

    // Write-domain scoreboard
    always @(posedge wclk) begin
        if (rst_n) begin

            if (full)
                full_cycles = full_cycles + 1;

            if (wr_en && !full) begin
                expected[wr_index] = din;
                wr_index = wr_index + 1;
                writes = writes + 1;
            end

        end
    end

    // Read-domain scoreboard
    always @(posedge rclk) begin
        if (rst_n) begin

            if (empty)
                empty_cycles = empty_cycles + 1;

            if (rd_en && !empty) begin

                if (rd_index >= wr_index) begin
                    $display("FAIL: Scoreboard underrun");
                    errors = errors + 1;
                end
                else if (dout !== expected[rd_index]) begin
                    $display(
                        "FAIL: Data mismatch read=%0d expected=%h actual=%h",
                        rd_index,
                        expected[rd_index],
                        dout
                    );

                    errors = errors + 1;
                end

                rd_index = rd_index + 1;
                reads = reads + 1;
            end

        end
    end

    // Randomized stimulus
    initial begin

        $dumpfile("sim/fifo_stress.vcd");
        $dumpvars(0, tb_fifo_stress);

        repeat (5) @(posedge wclk);
        @(negedge wclk);
        rst_n = 1;

        repeat (500) begin

            @(negedge wclk);

            wr_en = ($urandom_range(0, 99) < 75);
            din = next_data;

            if (wr_en)
                next_data = next_data + 1;

        end

        wr_en = 0;

        repeat (100) @(posedge rclk);

        $display("================================");
        $display("FIFO VERIFICATION RESULTS");
        $display("Writes: %0d", writes);
        $display("Reads: %0d", reads);
        $display("Full cycles: %0d", full_cycles);
        $display("Empty cycles: %0d", empty_cycles);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("FIFO STRESS PASS");
        else
            $fatal(1, "FIFO STRESS FAIL");

        $finish;

    end

    initial begin

        wait(rst_n);

        forever begin

            @(negedge rclk);

            rd_en = ($urandom_range(0, 99) < 65);

        end

    end

endmodule