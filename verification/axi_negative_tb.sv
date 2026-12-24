`timescale 1ns/1ps

module axi_negative_tb;

    logic clk = 0;
    logic reset;

    logic [31:0] awaddr;
    logic [2:0] awprot;
    logic awvalid;
    logic awready;

    logic [31:0] wdata;
    logic [3:0] wstrb;
    logic wvalid;
    logic wready;

    logic [1:0] bresp;
    logic bvalid;
    logic bready;

    logic [31:0] araddr;
    logic [2:0] arprot;
    logic arvalid;
    logic arready;

    logic [31:0] rdata;
    logic [1:0] rresp;
    logic rvalid;
    logic rready;

    integer passed = 0;
    integer failed = 0;
    integer previous_errors;

    axi_protocol_checker protocol_checker (.*);

    always #5 clk = ~clk;

    task tick;
        @(posedge clk);
        #1;
    endtask

    // Reset all interface signals

    task reset_interface;

        @(negedge clk);

        reset = 1;

        awaddr = 0;
        awprot = 0;
        awvalid = 0;
        awready = 0;

        wdata = 0;
        wstrb = 0;
        wvalid = 0;
        wready = 0;

        bresp = 0;
        bvalid = 0;
        bready = 0;

        araddr = 0;
        arprot = 0;
        arvalid = 0;
        arready = 0;

        rdata = 0;
        rresp = 0;
        rvalid = 0;
        rready = 0;

        repeat (2) tick;

        @(negedge clk);
        reset = 0;

    endtask

    // Verify expected error count

    task expect_errors(
        input integer expected,
        input string message
    );

        integer detected;

        detected =
            protocol_checker.errors - previous_errors;

        if (detected == expected) begin

            passed = passed + 1;

            $display(
                "PASS: %s (%0d violations detected)",
                message,
                detected
            );

        end

        else begin

            failed = failed + 1;

            $display(
                "FAIL: %s Expected=%0d Actual=%0d",
                message,
                expected,
                detected
            );

        end

    endtask

    initial begin

        $dumpfile("simulation/axi_negative.vcd");
        $dumpvars(0, axi_negative_tb);

        $display("\nEXPECTED PROTOCOL VIOLATION TESTS");

        // =====================================
        // TEST 1: AWVALID dropped during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        awvalid = 1;
        awaddr = 32'h04;

        tick;

        @(negedge clk);
        awvalid = 0;

        tick;

        expect_errors(
            1,
            "AWVALID violation detected"
        );

        // =====================================
        // TEST 2: AWADDR changes during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        awvalid = 1;
        awaddr = 32'h04;

        tick;

        @(negedge clk);
        awaddr = 32'h08;

        tick;

        expect_errors(
            1,
            "AWADDR violation detected"
        );

        // =====================================
        // TEST 3: WDATA changes during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        wvalid = 1;
        wdata = 32'h12345678;
        wstrb = 4'b1111;

        tick;

        @(negedge clk);
        wdata = 32'hFFFFFFFF;

        tick;

        expect_errors(
            1,
            "WDATA violation detected"
        );

        // =====================================
        // TEST 4: WSTRB changes during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        wvalid = 1;
        wdata = 32'h12345678;
        wstrb = 4'b1111;

        tick;

        @(negedge clk);
        wstrb = 4'b0101;

        tick;

        expect_errors(
            1,
            "WSTRB violation detected"
        );

        // =====================================
        // TEST 5: ARADDR changes during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        arvalid = 1;
        araddr = 32'h04;

        tick;

        @(negedge clk);
        araddr = 32'h0C;

        tick;

        expect_errors(
            1,
            "ARADDR violation detected"
        );

        // =====================================
        // TEST 6: Write response without request
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        bvalid = 1;
        bresp = 2'b00;

        tick;

        expect_errors(
            2,
            "Unexpected write response detected"
        );

        // =====================================
        // TEST 7: Read response without request
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        rvalid = 1;
        rdata = 32'h12345678;
        rresp = 2'b00;

        tick;

        expect_errors(
            1,
            "Unexpected read response detected"
        );

        // =====================================
        // TEST 8: BRESP changes during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        awvalid = 1;
        awready = 1;

        wvalid = 1;
        wready = 1;

        tick;

        @(negedge clk);

        awvalid = 0;
        wvalid = 0;

        bvalid = 1;
        bresp = 2'b00;

        tick;

        @(negedge clk);
        bresp = 2'b10;

        tick;

        expect_errors(
            1,
            "BRESP violation detected"
        );

        // =====================================
        // TEST 9: RDATA changes during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        arvalid = 1;
        arready = 1;

        tick;

        @(negedge clk);

        arvalid = 0;

        rvalid = 1;
        rdata = 32'h12345678;
        rresp = 2'b00;

        tick;

        @(negedge clk);
        rdata = 32'hFFFFFFFF;

        tick;

        expect_errors(
            1,
            "RDATA violation detected"
        );

        // =====================================
        // TEST 10: RVALID dropped during stall
        // =====================================

        reset_interface();

        previous_errors = protocol_checker.errors;

        arvalid = 1;
        arready = 1;

        tick;

        @(negedge clk);

        arvalid = 0;

        rvalid = 1;
        rdata = 32'hABCDEF12;
        rresp = 2'b00;

        tick;

        @(negedge clk);
        rvalid = 0;

        tick;

        expect_errors(
            1,
            "RVALID violation detected"
        );

        // =====================================
        // FINAL RESULTS
        // =====================================

        $display("\n================================");
        $display("NEGATIVE VERIFICATION RESULTS");
        $display("================================");

        $display("Passed tests : %0d", passed);
        $display("Failed tests : %0d", failed);

        $display(
            "Detected violations : %0d",
            protocol_checker.errors
        );

        $display("Expected violations : 11");

        $display("================================");

        if (failed != 0 ||
            protocol_checker.errors != 11)

            $fatal(1, "NEGATIVE TEST FAILED");

        $display("ALL NEGATIVE TESTS PASSED");

        $finish;

    end

    initial begin
        #100000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

endmodule