`timescale 1ns/1ps

module axi_r_channel_tb;

    reg clk;
    reg reset;

    reg response_generate;
    reg response_error;
    reg [31:0] response_data;
    wire response_ready;

    wire [31:0] rdata;
    wire [1:0] rresp;
    wire rvalid;
    reg rready;

    integer passed;
    integer failed;

    axi_r_channel dut (

        .clk(clk),
        .reset(reset),

        .response_generate(response_generate),
        .response_error(response_error),
        .response_data(response_data),
        .response_ready(response_ready),

        .rdata(rdata),
        .rresp(rresp),
        .rvalid(rvalid),
        .rready(rready)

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

        $dumpfile("simulation/axi_r_channel.vcd");
        $dumpvars(0, axi_r_channel_tb);

        passed = 0;
        failed = 0;

        reset = 1;
        response_generate = 0;
        response_error = 0;
        response_data = 0;
        rready = 0;

        repeat (2) tick;

        // Test 1: Reset

        check(rvalid == 0,
              "RVALID cleared during reset");

        check(rdata == 0,
              "RDATA cleared during reset");

        check(rresp == 2'b00,
              "RRESP cleared during reset");

        check(response_ready == 0,
              "Response generation disabled during reset");

        @(negedge clk);
        reset = 0;
        #1;

        check(response_ready == 1,
              "Channel ready after reset");

        // Test 2: Idle behaviour

        tick;

        check(rvalid == 0,
              "No response without request");

        check(response_ready == 1,
              "Channel remains ready while idle");

        // Test 3: Successful read

        @(negedge clk);
        response_generate = 1;
        response_error = 0;
        response_data = 32'h12345678;

        tick;

        check(rvalid == 1,
              "Read response generated");

        check(rdata == 32'h12345678,
              "Correct read data");

        check(rresp == 2'b00,
              "OKAY response generated");

        check(response_ready == 0,
              "New response blocked while pending");

        // Test 4: Backpressure

        @(negedge clk);
        response_generate = 0;
        rready = 0;

        repeat (4) tick;

        check(rvalid == 1,
              "RVALID held during backpressure");

        check(rdata == 32'h12345678,
              "RDATA stable during backpressure");

        check(rresp == 2'b00,
              "RRESP stable during backpressure");

        check(response_ready == 0,
              "Channel remains occupied");

        // Test 5: Prevent response overwrite

        @(negedge clk);
        response_generate = 1;
        response_error = 1;
        response_data = 32'hFFFFFFFF;

        tick;

        check(rdata == 32'h12345678,
              "Pending read data protected");

        check(rresp == 2'b00,
              "Pending response protected");

        check(rvalid == 1,
              "Pending response remains valid");

        // Test 6: Master accepts response

        @(negedge clk);
        response_generate = 0;
        rready = 1;

        tick;

        check(rvalid == 0,
              "Response cleared after handshake");

        check(response_ready == 1,
              "Channel ready for next response");

        // Test 7: Error response

        @(negedge clk);
        rready = 0;
        response_generate = 1;
        response_error = 1;
        response_data = 32'hFFFFFFFF;

        tick;

        check(rvalid == 1,
              "Error response generated");

        check(rdata == 32'b0,
              "Invalid read returns zero");

        check(rresp == 2'b10,
              "SLVERR response generated");

        check(response_ready == 0,
              "Error response occupies channel");

        // Test 8: Error response backpressure

        @(negedge clk);
        response_generate = 0;

        repeat (3) tick;

        check(rvalid == 1,
              "Error response remains valid");

        check(rdata == 32'b0,
              "Error read data remains stable");

        check(rresp == 2'b10,
              "Error response remains stable");

        // Test 9: Accept error response

        @(negedge clk);
        rready = 1;

        tick;

        check(rvalid == 0,
              "Error response accepted");

        check(response_ready == 1,
              "Ready after error response");

        // Test 10: Master already ready

        @(negedge clk);
        response_generate = 1;
        response_error = 0;
        response_data = 32'hAABBCCDD;
        rready = 1;

        tick;

        check(rvalid == 1,
              "Response generated when master ready");

        check(rdata == 32'hAABBCCDD,
              "Correct immediate-ready data");

        check(rresp == 2'b00,
              "Correct immediate-ready response");

        @(negedge clk);
        response_generate = 0;

        tick;

        check(rvalid == 0,
              "Response accepted on next clock");

        // Test 11: Reset during pending response

        @(negedge clk);
        rready = 0;
        response_generate = 1;
        response_error = 0;
        response_data = 32'hDEADBEEF;

        tick;

        check(rvalid == 1,
              "Response pending before reset");

        @(negedge clk);
        reset = 1;
        response_generate = 0;

        tick;

        check(rvalid == 0,
              "Reset clears pending response");

        check(rdata == 0,
              "Reset clears read data");

        check(rresp == 2'b00,
              "Reset clears response status");

        check(response_ready == 0,
              "Response generation disabled by reset");

        // Final results

        $display("\n================================");
        $display("AXI READ DATA TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "R CHANNEL TEST FAILED");

        $finish;

    end

endmodule