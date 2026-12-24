`timescale 1ns/1ps

module axi_aw_channel_tb;

    reg clk;
    reg reset;

    reg [31:0] awaddr;
    reg [2:0] awprot;
    reg awvalid;
    wire awready;

    reg address_consume;

    wire [31:0] stored_address;
    wire [2:0] stored_protection;
    wire address_pending;

    integer passed;
    integer failed;

    axi_aw_channel dut (

        .clk(clk),
        .reset(reset),

        .awaddr(awaddr),
        .awprot(awprot),
        .awvalid(awvalid),
        .awready(awready),

        .address_consume(address_consume),
        .stored_address(stored_address),
        .stored_protection(stored_protection),
        .address_pending(address_pending)

    );

    initial clk = 0;
    always #5 clk = ~clk;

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

        $dumpfile("simulation/axi_aw_channel.vcd");
        $dumpvars(0, axi_aw_channel_tb);

        passed = 0;
        failed = 0;

        reset = 1;
        awaddr = 0;
        awprot = 0;
        awvalid = 0;
        address_consume = 0;

        repeat (2) tick;

        // Test 1: Reset
        check(awready == 0,
              "AWREADY low during reset");

        check(address_pending == 0,
              "No pending address after reset");

        check(stored_address == 0,
              "Stored address cleared");

        check(stored_protection == 0,
              "Protection bits cleared");

        @(negedge clk);
        reset = 0;
        #1;

        check(awready == 1,
              "Ready after reset");

        // Test 2: No valid address
        @(negedge clk);
        awaddr = 32'h00000004;
        awvalid = 0;

        tick;

        check(address_pending == 0,
              "No capture without AWVALID");

        check(stored_address == 0,
              "Address unchanged without handshake");

        // Test 3: Successful handshake
        @(negedge clk);
        awaddr = 32'h00000008;
        awprot = 3'b010;
        awvalid = 1;

        tick;

        check(address_pending == 1,
              "Address captured");

        check(stored_address == 32'h00000008,
              "Correct stored address");

        check(stored_protection == 3'b010,
              "Correct protection bits");

        check(awready == 0,
              "Backpressure when buffer full");

        // Test 4: Prevent overwrite
        @(negedge clk);
        awaddr = 32'h0000000C;
        awprot = 3'b001;
        awvalid = 1;

        repeat (3) tick;

        check(stored_address == 32'h00000008,
              "Pending address protected");

        check(stored_protection == 3'b010,
              "Pending protection bits preserved");

        check(address_pending == 1,
              "Address remains pending");

        check(awready == 0,
              "READY remains low while full");

        // Test 5: Consume first address
        @(negedge clk);
        address_consume = 1;

        tick;

        check(address_pending == 0,
              "Address released after consume");

        check(awready == 1,
              "READY restored");

        // Test 6: Accept waiting address
        @(negedge clk);
        address_consume = 0;

        tick;

        check(stored_address == 32'h0000000C,
              "Second address accepted");

        check(stored_protection == 3'b001,
              "Second protection value accepted");

        check(address_pending == 1,
              "Second address pending");

        // Test 7: Release second address
        @(negedge clk);
        awvalid = 0;
        address_consume = 1;

        tick;

        check(address_pending == 0,
              "Second address consumed");

        check(awready == 1,
              "Channel ready for next transfer");

        // Test 8: Consume empty buffer
        tick;

        check(address_pending == 0,
              "Empty consume has no effect");

        // Test 9: Reset with pending address
        @(negedge clk);
        address_consume = 0;
        awaddr = 32'h0000003C;
        awprot = 3'b111;
        awvalid = 1;

        tick;

        check(address_pending == 1,
              "Address pending before reset");

        @(negedge clk);
        reset = 1;
        awvalid = 0;

        tick;

        check(address_pending == 0,
              "Reset clears pending address");

        check(stored_address == 0,
              "Reset clears stored address");

        check(stored_protection == 0,
              "Reset clears protection bits");

        check(awready == 0,
              "READY disabled during reset");

        $display("\n================================");
        $display("AXI WRITE ADDRESS TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "AW CHANNEL TEST FAILED");

        $finish;

    end

endmodule