`timescale 1ns/1ps

module axi_ar_channel_tb;

    reg clk;
    reg reset;

    reg [31:0] araddr;
    reg [2:0] arprot;
    reg arvalid;
    wire arready;

    reg address_consume;

    wire [31:0] stored_address;
    wire [2:0] stored_protection;
    wire address_pending;

    integer passed;
    integer failed;

    axi_ar_channel dut (

        .clk(clk),
        .reset(reset),

        .araddr(araddr),
        .arprot(arprot),
        .arvalid(arvalid),
        .arready(arready),

        .address_consume(address_consume),
        .stored_address(stored_address),
        .stored_protection(stored_protection),
        .address_pending(address_pending)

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

        $dumpfile("simulation/axi_ar_channel.vcd");
        $dumpvars(0, axi_ar_channel_tb);

        passed = 0;
        failed = 0;

        reset = 1;
        araddr = 0;
        arprot = 0;
        arvalid = 0;
        address_consume = 0;

        repeat (2) tick;

        // Test 1: Reset

        check(arready == 0,
              "ARREADY low during reset");

        check(address_pending == 0,
              "No pending address after reset");

        check(stored_address == 0,
              "Stored address cleared");

        check(stored_protection == 0,
              "Protection bits cleared");

        @(negedge clk);
        reset = 0;
        #1;

        check(arready == 1,
              "Ready after reset");

        // Test 2: No valid read request

        @(negedge clk);
        araddr = 32'h00000004;
        arvalid = 0;

        tick;

        check(address_pending == 0,
              "No capture without ARVALID");

        check(stored_address == 0,
              "Address unchanged without handshake");

        // Test 3: Successful read address handshake

        @(negedge clk);
        araddr = 32'h00000008;
        arprot = 3'b010;
        arvalid = 1;

        tick;

        check(address_pending == 1,
              "Read address captured");

        check(stored_address == 32'h00000008,
              "Correct stored read address");

        check(stored_protection == 3'b010,
              "Correct protection bits");

        check(arready == 0,
              "Backpressure when buffer full");

        // Test 4: Prevent address overwrite

        @(negedge clk);
        araddr = 32'h00000010;
        arprot = 3'b001;
        arvalid = 1;

        repeat (3) tick;

        check(stored_address == 32'h00000008,
              "Pending address protected");

        check(stored_protection == 3'b010,
              "Protection bits preserved");

        check(address_pending == 1,
              "Read address remains pending");

        check(arready == 0,
              "READY remains low while full");

        // Test 5: Consume first address

        @(negedge clk);
        address_consume = 1;

        tick;

        check(address_pending == 0,
              "Address released after consume");

        check(arready == 1,
              "READY restored");

        // Test 6: Accept waiting address

        @(negedge clk);
        address_consume = 0;

        tick;

        check(stored_address == 32'h00000010,
              "Second read address accepted");

        check(stored_protection == 3'b001,
              "Second protection value accepted");

        check(address_pending == 1,
              "Second address pending");

        // Test 7: Release second address

        @(negedge clk);
        arvalid = 0;
        address_consume = 1;

        tick;

        check(address_pending == 0,
              "Second address consumed");

        check(arready == 1,
              "Channel ready for next request");

        // Test 8: Consume empty buffer

        tick;

        check(address_pending == 0,
              "Empty consume has no effect");

        // Test 9: Invalid address capture
        // Validation occurs in the register bank.

        @(negedge clk);
        address_consume = 0;
        araddr = 32'h00000040;
        arprot = 3'b111;
        arvalid = 1;

        tick;

        check(address_pending == 1,
              "Invalid address request captured");

        check(stored_address == 32'h00000040,
              "Invalid address forwarded for validation");

        check(stored_protection == 3'b111,
              "Protection bits captured");

        // Test 10: Reset with pending address

        @(negedge clk);
        reset = 1;
        arvalid = 0;

        tick;

        check(address_pending == 0,
              "Reset clears pending address");

        check(stored_address == 0,
              "Reset clears stored address");

        check(stored_protection == 0,
              "Reset clears protection bits");

        check(arready == 0,
              "READY disabled during reset");

        // Final results

        $display("\n================================");
        $display("AXI READ ADDRESS TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "AR CHANNEL TEST FAILED");

        $finish;

    end

endmodule