`timescale 1ns/1ps

module axi_b_channel_tb;

    reg clk;
    reg reset;

    reg response_generate;
    reg response_error;
    wire response_ready;

    wire [1:0] bresp;
    wire bvalid;
    reg bready;

    integer passed;
    integer failed;

    axi_b_channel dut (

        .clk(clk),
        .reset(reset),

        .response_generate(response_generate),
        .response_error(response_error),
        .response_ready(response_ready),

        .bresp(bresp),
        .bvalid(bvalid),
        .bready(bready)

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

        $dumpfile("simulation/axi_b_channel.vcd");
        $dumpvars(0, axi_b_channel_tb);

        passed = 0;
        failed = 0;

        reset = 1;
        response_generate = 0;
        response_error = 0;
        bready = 0;

        repeat (2) tick;

        // Test 1: Reset

        check(bvalid == 0,
              "BVALID cleared during reset");

        check(bresp == 2'b00,
              "BRESP cleared during reset");

        check(response_ready == 0,
              "Response generation disabled during reset");

        @(negedge clk);
        reset = 0;
        #1;

        check(response_ready == 1,
              "Channel ready after reset");

        // Test 2: Idle behaviour

        tick;

        check(bvalid == 0,
              "No response without generation request");

        check(response_ready == 1,
              "Channel remains ready while idle");

        // Test 3: Successful write response

        @(negedge clk);
        response_generate = 1;
        response_error = 0;

        tick;

        check(bvalid == 1,
              "Successful response generated");

        check(bresp == 2'b00,
              "OKAY response generated");

        check(response_ready == 0,
              "New response blocked while pending");

        // Test 4: Backpressure

        @(negedge clk);
        response_generate = 0;
        bready = 0;

        repeat (4) tick;

        check(bvalid == 1,
              "BVALID held during backpressure");

        check(bresp == 2'b00,
              "BRESP stable during backpressure");

        check(response_ready == 0,
              "Channel remains occupied");

        // Test 5: Prevent response overwrite

        @(negedge clk);
        response_generate = 1;
        response_error = 1;

        tick;

        check(bresp == 2'b00,
              "Pending response protected");

        check(bvalid == 1,
              "Pending response remains valid");

        // Test 6: Master accepts response

        @(negedge clk);
        response_generate = 0;
        bready = 1;

        tick;

        check(bvalid == 0,
              "Response cleared after handshake");

        check(response_ready == 1,
              "Channel ready for next response");

        // Test 7: Error response

        @(negedge clk);
        bready = 0;
        response_generate = 1;
        response_error = 1;

        tick;

        check(bvalid == 1,
              "Error response generated");

        check(bresp == 2'b10,
              "SLVERR response generated");

        check(response_ready == 0,
              "Error response occupies channel");

        // Test 8: Error response backpressure

        @(negedge clk);
        response_generate = 0;

        repeat (3) tick;

        check(bvalid == 1,
              "Error response remains valid");

        check(bresp == 2'b10,
              "Error response remains stable");

        // Test 9: Accept error response

        @(negedge clk);
        bready = 1;

        tick;

        check(bvalid == 0,
              "Error response accepted");

        check(response_ready == 1,
              "Ready after error response");

        // Test 10: Master already ready

        @(negedge clk);
        response_generate = 1;
        response_error = 0;
        bready = 1;

        tick;

        check(bvalid == 1,
              "Response generated when master ready");

        check(bresp == 2'b00,
              "Correct immediate-ready response");

        @(negedge clk);
        response_generate = 0;

        tick;

        check(bvalid == 0,
              "Response accepted on next clock");

        // Test 11: Reset during pending response

        @(negedge clk);
        bready = 0;
        response_generate = 1;
        response_error = 1;

        tick;

        check(bvalid == 1,
              "Response pending before reset");

        @(negedge clk);
        reset = 1;
        response_generate = 0;

        tick;

        check(bvalid == 0,
              "Reset clears pending response");

        check(bresp == 2'b00,
              "Reset clears error response");

        check(response_ready == 0,
              "Response generation disabled by reset");

        // Final results

        $display("\n================================");
        $display("AXI WRITE RESPONSE TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "B CHANNEL TEST FAILED");

        $finish;

    end

endmodule