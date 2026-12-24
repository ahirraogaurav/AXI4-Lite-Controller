`timescale 1ns/1ps

module axi_top_tb;

    reg clk = 0;
    reg reset;

    // Application write interface

    reg write_start;
    reg [31:0] write_address;
    reg [31:0] write_data;
    reg [3:0] write_strobe;

    wire write_busy;
    wire write_done;
    wire [1:0] write_response;

    // Application read interface

    reg read_start;
    reg [31:0] read_address;

    wire read_busy;
    wire read_done;
    wire [31:0] read_data;
    wire [1:0] read_response;

    integer passed = 0;
    integer failed = 0;
    integer i;

    axi_top dut (.*);

    // Clock generation

    always #5 clk = ~clk;

    // Simulation timeout

    initial begin
        #100000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

    // Verification task

    task check;

        input condition;
        input [799:0] message;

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

    // Application write transaction

    task app_write;

        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;
        input [1:0] expected_response;

        begin

            @(negedge clk);

            while (write_busy !== 1'b0)
                @(negedge clk);

            write_address = address;
            write_data = data;
            write_strobe = strobe;
            write_start = 1;

            @(negedge clk);

            write_start = 0;

            check(write_busy,
                  "Write controller accepted request");

            while (write_done !== 1'b1)
                @(negedge clk);

            check(write_response === expected_response,
                  "Correct application write response");

            check(!write_busy,
                  "Write controller returned to idle");

        end

    endtask

    // Application read transaction

    task app_read;

        input [31:0] address;
        input [31:0] expected_data;
        input [1:0] expected_response;

        begin

            @(negedge clk);

            while (read_busy !== 1'b0)
                @(negedge clk);

            read_address = address;
            read_start = 1;

            @(negedge clk);

            read_start = 0;

            check(read_busy,
                  "Read controller accepted request");

            while (read_done !== 1'b1)
                @(negedge clk);

            check(read_data === expected_data,
                  "Correct application read data");

            check(read_response === expected_response,
                  "Correct application read response");

            check(!read_busy,
                  "Read controller returned to idle");

        end

    endtask

    initial begin

        $dumpfile("simulation/axi_top.vcd");
        $dumpvars(0, axi_top_tb);

        reset = 1;

        write_start = 0;
        write_address = 0;
        write_data = 0;
        write_strobe = 0;

        read_start = 0;
        read_address = 0;

        repeat (2) @(posedge clk);
        #1;

        // =================================
        // TEST 1: RESET
        // =================================

        $display("\n--- SYSTEM RESET TEST ---");

        check(!write_busy, "Write controller idle");
        check(!read_busy, "Read controller idle");
        check(!write_done, "Write done cleared");
        check(!read_done, "Read done cleared");

        @(negedge clk);
        reset = 0;

        // =================================
        // TEST 2: INITIAL REGISTER VALUES
        // =================================

        $display("\n--- INITIAL REGISTER TEST ---");

        for (i = 0; i < 16; i = i + 1)

            app_read(
                i * 4,
                32'b0,
                2'b00
            );

        // =================================
        // TEST 3: WRITE ALL REGISTERS
        // =================================

        $display("\n--- FULL REGISTER WRITE TEST ---");

        for (i = 0; i < 16; i = i + 1)

            app_write(
                i * 4,
                32'hABCD0000 + i,
                4'b1111,
                2'b00
            );

        // =================================
        // TEST 4: READ ALL REGISTERS
        // =================================

        $display("\n--- FULL REGISTER READ TEST ---");

        for (i = 0; i < 16; i = i + 1)

            app_read(
                i * 4,
                32'hABCD0000 + i,
                2'b00
            );

        // =================================
        // TEST 5: PARTIAL BYTE WRITE
        // =================================

        $display("\n--- PARTIAL BYTE WRITE TEST ---");

        app_write(
            32'h00,
            32'h11223344,
            4'b1111,
            2'b00
        );

        app_write(
            32'h00,
            32'hAABBCCDD,
            4'b0101,
            2'b00
        );

        app_read(
            32'h00,
            32'h11BB33DD,
            2'b00
        );

        // =================================
        // TEST 6: ZERO STROBE
        // =================================

        $display("\n--- ZERO STROBE TEST ---");

        app_write(
            32'h00,
            32'hFFFFFFFF,
            4'b0000,
            2'b00
        );

        app_read(
            32'h00,
            32'h11BB33DD,
            2'b00
        );

        // =================================
        // TEST 7: INVALID ADDRESSES
        // =================================

        $display("\n--- INVALID ADDRESS TEST ---");

        app_write(
            32'h40,
            32'hFFFFFFFF,
            4'b1111,
            2'b10
        );

        app_write(
            32'h01,
            32'hFFFFFFFF,
            4'b1111,
            2'b10
        );

        app_read(
            32'h40,
            32'b0,
            2'b10
        );

        app_read(
            32'h01,
            32'b0,
            2'b10
        );

        // Verify invalid writes did not
        // corrupt valid register contents

        app_read(
            32'h00,
            32'h11BB33DD,
            2'b00
        );

        // =================================
        // TEST 8: CONCURRENT READ AND WRITE
        // =================================

        $display("\n--- CONCURRENT ACCESS TEST ---");

        fork

            app_write(
                32'h10,
                32'hCAFEBABE,
                4'b1111,
                2'b00
            );

            app_read(
                32'h0C,
                32'hABCD0003,
                2'b00
            );

        join

        app_read(
            32'h10,
            32'hCAFEBABE,
            2'b00
        );

        // =================================
        // TEST 9: REPEATED TRANSACTIONS
        // =================================

        $display("\n--- REPEATED TRANSACTION TEST ---");

        for (i = 0; i < 10; i = i + 1) begin

            app_write(
                32'h14,
                32'h12340000 + i,
                4'b1111,
                2'b00
            );

            app_read(
                32'h14,
                32'h12340000 + i,
                2'b00
            );

        end

        // =================================
        // TEST 10: RESET DURING TRANSACTIONS
        // =================================

        $display("\n--- ACTIVE RESET TEST ---");

        @(negedge clk);

        write_start = 1;
        write_address = 32'h20;
        write_data = 32'hDEADBEEF;
        write_strobe = 4'b1111;

        read_start = 1;
        read_address = 32'h10;

        @(negedge clk);

        check(write_busy,
              "Write active before reset");

        check(read_busy,
              "Read active before reset");

        reset = 1;
        write_start = 0;
        read_start = 0;

        repeat (2) @(posedge clk);
        #1;

        check(!write_busy,
              "Reset clears write controller");

        check(!read_busy,
              "Reset clears read controller");

        check(!write_done,
              "Reset clears write completion");

        check(!read_done,
              "Reset clears read completion");

        // =================================
        // TEST 11: FINAL REGISTER RESET
        // =================================

        $display("\n--- FINAL REGISTER RESET TEST ---");

        @(negedge clk);
        reset = 0;

        for (i = 0; i < 16; i = i + 1)

            app_read(
                i * 4,
                32'b0,
                2'b00
            );

        // =================================
        // TEST 12: RECOVERY AFTER RESET
        // =================================

        $display("\n--- RESET RECOVERY TEST ---");

        app_write(
            32'h3C,
            32'h87654321,
            4'b1111,
            2'b00
        );

        app_read(
            32'h3C,
            32'h87654321,
            2'b00
        );

        // =================================
        // FINAL RESULTS
        // =================================

        $display("\n================================");
        $display("AXI COMPLETE SYSTEM TEST RESULTS");
        $display("================================");

        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);

        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "AXI SYSTEM TEST FAILED");

        $finish;

    end

endmodule