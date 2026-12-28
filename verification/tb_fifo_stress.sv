`timescale 1ns/1ps

module tb_fifo_stress;

    localparam DATA_W = 16;
    localparam ADDR_W = 3;
    localparam DEPTH = 1 << ADDR_W;
    localparam MAX_TXN = 4096;

    reg wclk = 0;
    reg rclk = 0;
    reg rst_n = 0;

    reg wr_en = 0;
    reg rd_en = 0;
    reg [DATA_W-1:0] din = 0;

    wire [DATA_W-1:0] dout;
    wire full;
    wire empty;

    reg [DATA_W-1:0] expected [0:MAX_TXN-1];

    integer wr_index = 0;
    integer rd_index = 0;

    integer writes = 0;
    integer reads = 0;
    integer full_cycles = 0;
    integer empty_cycles = 0;
    integer blocked_writes = 0;
    integer blocked_reads = 0;
    integer reset_events = 0;
    integer errors = 0;

    integer seed = 32'h12345678;
    integer random_value;

    reg [ADDR_W:0] previous_wgray = 0;
    reg [ADDR_W:0] previous_rgray = 0;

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

    function integer count_ones;
        input [ADDR_W:0] value;
        integer i;
        begin
            count_ones = 0;
            for (i = 0; i <= ADDR_W; i = i + 1)
                if (value[i])
                    count_ones = count_ones + 1;
        end
    endfunction

    // Write-domain scoreboard and coverage
    always @(posedge wclk) begin
        if (rst_n) begin

            if (full)
                full_cycles = full_cycles + 1;

            if (wr_en && full)
                blocked_writes = blocked_writes + 1;

            if (wr_en && !full) begin

                if (wr_index >= MAX_TXN) begin
                    $fatal(1, "Scoreboard capacity exceeded");
                end

                expected[wr_index] = din;
                wr_index = wr_index + 1;
                writes = writes + 1;
            end
        end
    end

    // Read-domain scoreboard and coverage
    always @(posedge rclk) begin
        if (rst_n) begin

            if (empty)
                empty_cycles = empty_cycles + 1;

            if (rd_en && empty)
                blocked_reads = blocked_reads + 1;

            if (rd_en && !empty) begin

                if (rd_index >= wr_index) begin
                    $display("FAIL: Scoreboard underrun");
                    errors = errors + 1;
                end
                else if (dout !== expected[rd_index]) begin
                    $display(
                        "FAIL: Data mismatch at read %0d expected=%h actual=%h",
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

    // Gray-code transition assertions
    always @(negedge wclk) begin
        if (!rst_n)
            previous_wgray = 0;
        else begin
            if (count_ones(dut.wgray ^ previous_wgray) > 1) begin
                $display("FAIL: Write Gray pointer changed multiple bits");
                errors = errors + 1;
            end
            previous_wgray = dut.wgray;
        end
    end

    always @(negedge rclk) begin
        if (!rst_n)
            previous_rgray = 0;
        else begin
            if (count_ones(dut.rgray ^ previous_rgray) > 1) begin
                $display("FAIL: Read Gray pointer changed multiple bits");
                errors = errors + 1;
            end
            previous_rgray = dut.rgray;
        end
    end

    task automatic apply_reset;
        begin
            wr_en = 0;
            rd_en = 0;
            rst_n = 0;

            repeat (5) @(negedge wclk);
            repeat (5) @(negedge rclk);

            wr_index = 0;
            rd_index = 0;
            reset_events = reset_events + 1;

            rst_n = 1;
        end
    endtask

    task automatic random_traffic;
        input integer cycles;
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin

                @(negedge wclk);

                random_value = $random(seed);
                wr_en = (($unsigned(random_value) % 100) < 75);

                din = next_data;

                if (wr_en)
                    next_data = next_data + 1;

            end

            wr_en = 0;
        end
    endtask

    initial begin
        $dumpfile("sim/fifo_stress.vcd");
        $dumpvars(0, tb_fifo_stress);

        apply_reset();

        // Fill FIFO to exercise full boundary
        rd_en = 0;
        wr_en = 1;

        repeat (DEPTH + 10) @(negedge wclk);

        wr_en = 0;

        // Drain FIFO to exercise empty boundary
        rd_en = 1;

        repeat (DEPTH + 15) @(negedge rclk);

        rd_en = 0;

        // Randomized traffic
        fork
            random_traffic(500);

            begin
                repeat (500) begin
                    @(negedge rclk);
                    random_value = $random(seed);
                    rd_en = (($unsigned(random_value) % 100) < 65);
                end
                rd_en = 0;
            end
        join

        // Reset during activity
        apply_reset();

        // Verify recovery after reset
        fork
            random_traffic(300);

            begin
                repeat (300) begin
                    @(negedge rclk);
                    random_value = $random(seed);
                    rd_en = (($unsigned(random_value) % 100) < 70);
                end
                rd_en = 0;
            end
        join

        // Drain remaining FIFO contents
        rd_en = 1;
        repeat (DEPTH + 20) @(negedge rclk);
        rd_en = 0;

        repeat (5) @(posedge rclk);

        $display("====================================");
        $display("ADVANCED FIFO VERIFICATION RESULTS");
        $display("Writes: %0d", writes);
        $display("Reads: %0d", reads);
        $display("Full cycles: %0d", full_cycles);
        $display("Empty cycles: %0d", empty_cycles);
        $display("Blocked writes: %0d", blocked_writes);
        $display("Blocked reads: %0d", blocked_reads);
        $display("Reset events: %0d", reset_events);
        $display("Errors: %0d", errors);

        if (errors != 0)
            $fatal(1, "FIFO VERIFICATION FAILED");

        if (wr_index != rd_index)
            $fatal(1, "FIFO SCOREBOARD NOT EMPTY");

        if (full_cycles == 0 || empty_cycles == 0)
            $fatal(1, "FIFO BOUNDARY COVERAGE INCOMPLETE");

        if (blocked_writes == 0 || blocked_reads == 0)
            $fatal(1, "FIFO BLOCKED OPERATION COVERAGE INCOMPLETE");

        if (reset_events < 2)
            $fatal(1, "RESET COVERAGE INCOMPLETE");

        $display("ADVANCED FIFO VERIFICATION PASS");
        $finish;
    end

endmodule