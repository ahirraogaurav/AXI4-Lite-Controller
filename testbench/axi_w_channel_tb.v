`timescale 1ns/1ps

module axi_w_channel_tb;

    reg clk;
    reg reset;

    reg [31:0] wdata;
    reg [3:0] wstrb;
    reg wvalid;
    wire wready;

    reg data_consume;

    wire [31:0] stored_data;
    wire [3:0] stored_strobe;
    wire data_pending;

    integer passed;
    integer failed;

    axi_w_channel dut (

        .clk(clk),
        .reset(reset),

        .wdata(wdata),
        .wstrb(wstrb),
        .wvalid(wvalid),
        .wready(wready),

        .data_consume(data_consume),
        .stored_data(stored_data),
        .stored_strobe(stored_strobe),
        .data_pending(data_pending)

    );

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Verification task
    task check;

        input condition;
        input [8*100-1:0] message;

        begin

            if (condition === 1'b1) begin

                passed = passed + 1;
                $display("PASS: %0s", message);

            end

            else begin

                failed = failed + 1;
                $display("FAIL: %0s", message);

            end

        end

    endtask

    task tick;

        begin

            @(posedge clk);
            #1;

        end

    endtask

    initial begin

        $dumpfile("simulation/axi_w_channel.vcd");
        $dumpvars(0, axi_w_channel_tb);

        passed = 0;
        failed = 0;

        reset = 1;
        wdata = 0;
        wstrb = 0;
        wvalid = 0;
        data_consume = 0;

        repeat (2) tick;

        // Test 1: Reset

        check(wready == 0,
              "WREADY low during reset");

        check(data_pending == 0,
              "No pending data after reset");

        check(stored_data == 0,
              "Stored data cleared");

        check(stored_strobe == 0,
              "Stored strobe cleared");

        @(negedge clk);
        reset = 0;
        #1;

        check(wready == 1,
              "Ready after reset");

        // Test 2: No valid data

        @(negedge clk);
        wdata = 32'hFFFFFFFF;
        wstrb = 4'b1111;
        wvalid = 0;

        tick;

        check(data_pending == 0,
              "No capture without WVALID");

        check(stored_data == 0,
              "Data unchanged without handshake");

        // Test 3: Full data transfer

        @(negedge clk);
        wdata = 32'h12345678;
        wstrb = 4'b1111;
        wvalid = 1;

        tick;

        check(data_pending == 1,
              "Write data captured");

        check(stored_data == 32'h12345678,
              "Correct stored data");

        check(stored_strobe == 4'b1111,
              "Correct full write strobe");

        check(wready == 0,
              "Backpressure when buffer full");

        // Test 4: Prevent overwrite

        @(negedge clk);
        wdata = 32'hAABBCCDD;
        wstrb = 4'b0101;
        wvalid = 1;

        repeat (3) tick;

        check(stored_data == 32'h12345678,
              "Pending data protected");

        check(stored_strobe == 4'b1111,
              "Pending strobe protected");

        check(data_pending == 1,
              "Data remains pending");

        check(wready == 0,
              "READY remains low while full");

        // Test 5: Consume first data

        @(negedge clk);
        data_consume = 1;

        tick;

        check(data_pending == 0,
              "Data released after consume");

        check(wready == 1,
              "READY restored");

        // Test 6: Partial byte transfer

        @(negedge clk);
        data_consume = 0;

        tick;

        check(stored_data == 32'hAABBCCDD,
              "Second data accepted");

        check(stored_strobe == 4'b0101,
              "Partial write strobe accepted");

        check(data_pending == 1,
              "Second data pending");

        // Test 7: Release second data

        @(negedge clk);
        wvalid = 0;
        data_consume = 1;

        tick;

        check(data_pending == 0,
              "Second data consumed");

        check(wready == 1,
              "Channel ready again");

        // Test 8: Consume empty buffer

        tick;

        check(data_pending == 0,
              "Empty consume has no effect");

        // Test 9: Zero strobe transfer

        @(negedge clk);
        data_consume = 0;
        wdata = 32'hDEADBEEF;
        wstrb = 4'b0000;
        wvalid = 1;

        tick;

        check(data_pending == 1,
              "Zero strobe transaction accepted");

        check(stored_data == 32'hDEADBEEF,
              "Zero strobe data captured");

        check(stored_strobe == 4'b0000,
              "Zero strobe preserved");

        // Test 10: Reset with pending data

        @(negedge clk);
        reset = 1;
        wvalid = 0;

        tick;

        check(data_pending == 0,
              "Reset clears pending data");

        check(stored_data == 0,
              "Reset clears stored data");

        check(stored_strobe == 0,
              "Reset clears stored strobe");

        check(wready == 0,
              "READY disabled during reset");

        // Final results

        $display("\n================================");
        $display("AXI WRITE DATA TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "W CHANNEL TEST FAILED");

        $finish;

    end

endmodule