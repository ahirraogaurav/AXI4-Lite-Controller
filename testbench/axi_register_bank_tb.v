`timescale 1ns/1ps

module axi_register_bank_tb;

    reg clk;
    reg reset;

    reg write_enable;
    reg [31:0] write_address;
    reg [31:0] write_data;
    reg [3:0] write_strobe;

    reg [31:0] read_address;

    wire [31:0] read_data;
    wire write_error;
    wire read_error;

    integer passed;
    integer failed;
    integer i;

    axi_register_bank dut (

        .clk(clk),
        .reset(reset),

        .write_enable(write_enable),
        .write_address(write_address),
        .write_data(write_data),
        .write_strobe(write_strobe),

        .read_address(read_address),
        .read_data(read_data),

        .write_error(write_error),
        .read_error(read_error)

    );

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Write task
    task write_register;

        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;

        begin

            @(negedge clk);

            write_enable = 1;
            write_address = address;
            write_data = data;
            write_strobe = strobe;

            @(posedge clk);
            #1;

            write_enable = 0;

        end

    endtask

    // Check register value
    task check_register;

        input [31:0] address;
        input [31:0] expected;

        begin

            read_address = address;
            #1;

            if (read_data === expected) begin

                passed = passed + 1;

                $display(
                    "PASS: Address=%h Data=%h",
                    address, read_data
                );

            end

            else begin

                failed = failed + 1;

                $display(
                    "FAIL: Address=%h Expected=%h Actual=%h",
                    address, expected, read_data
                );

            end

        end

    endtask

    // Check address errors
    task check_errors;

        input [31:0] address;
        input expected_error;

        begin

            write_address = address;
            read_address = address;

            #1;

            if ((write_error === expected_error) &&
                (read_error === expected_error)) begin

                passed = passed + 1;

                $display(
                    "PASS: Address=%h Error=%b",
                    address, expected_error
                );

            end

            else begin

                failed = failed + 1;

                $display(
                    "FAIL: Address validation %h",
                    address
                );

            end

        end

    endtask

    initial begin

        $dumpfile("simulation/axi_register_bank.vcd");
        $dumpvars(0, axi_register_bank_tb);

        passed = 0;
        failed = 0;

        reset = 1;

        write_enable = 0;
        write_address = 0;
        write_data = 0;
        write_strobe = 0;
        read_address = 0;

        repeat (2) @(posedge clk);
        #1;
        reset = 0;

        // Test 1: Reset all registers
        $display("\n--- RESET TEST ---");

        for (i = 0; i < 16; i = i + 1)
            check_register(i*4, 32'b0);

        // Test 2: Write all registers
        $display("\n--- FULL WRITE TEST ---");

        for (i = 0; i < 16; i = i + 1)
            write_register(
                i*4,
                32'hA0000000 + i,
                4'b1111
            );

        // Test 3: Read all registers
        $display("\n--- READ TEST ---");

        for (i = 0; i < 16; i = i + 1)
            check_register(
                i*4,
                32'hA0000000 + i
            );

        // Test 4: Partial byte writes
        $display("\n--- WSTRB TEST ---");

        write_register(
            32'h00, 32'h11223344, 4'b1111
        );

        write_register(
            32'h00, 32'hAABBCCDD, 4'b0001
        );
        check_register(32'h00, 32'h112233DD);

        write_register(
            32'h00, 32'hAABBCCDD, 4'b0010
        );
        check_register(32'h00, 32'h1122CCDD);

        write_register(
            32'h00, 32'hAABBCCDD, 4'b0100
        );
        check_register(32'h00, 32'h11BBCCDD);

        write_register(
            32'h00, 32'hAABBCCDD, 4'b1000
        );
        check_register(32'h00, 32'hAABBCCDD);

        // Test 5: Zero strobe
        write_register(
            32'h00, 32'hFFFFFFFF, 4'b0000
        );
        check_register(32'h00, 32'hAABBCCDD);

        // Test 6: Multiple byte strobes
        write_register(
            32'h00, 32'h11223344, 4'b1111
        );

        write_register(
            32'h00, 32'hAABBCCDD, 4'b0101
        );
        check_register(32'h00, 32'h11BB33DD);

        // Test 7: Address validation
        $display("\n--- ADDRESS VALIDATION ---");

        check_errors(32'h00000000, 1'b0);
        check_errors(32'h00000004, 1'b0);
        check_errors(32'h0000003C, 1'b0);

        check_errors(32'h00000001, 1'b1);
        check_errors(32'h00000002, 1'b1);
        check_errors(32'h00000003, 1'b1);
        check_errors(32'h00000040, 1'b1);
        check_errors(32'hFFFFFFFF, 1'b1);

        // Test 8: Invalid writes
        $display("\n--- INVALID WRITE TEST ---");

        write_register(
            32'h40, 32'hFFFFFFFF, 4'b1111
        );
        check_register(32'h00, 32'h11BB33DD);

        write_register(
            32'h01, 32'hFFFFFFFF, 4'b1111
        );
        check_register(32'h00, 32'h11BB33DD);

        // Test 9: Invalid reads
        $display("\n--- INVALID READ TEST ---");

        check_register(32'h40, 32'h00000000);
        check_register(32'h01, 32'h00000000);

        // Test 10: Write disabled
        $display("\n--- WRITE DISABLE TEST ---");

        @(negedge clk);

        write_enable = 0;
        write_address = 32'h00;
        write_data = 32'hFFFFFFFF;
        write_strobe = 4'b1111;

        @(posedge clk);
        #1;

        check_register(32'h00, 32'h11BB33DD);

        // Test 11: Reset after writes
        $display("\n--- SECOND RESET TEST ---");

        @(negedge clk);
        reset = 1;

        @(posedge clk);
        #1;
        reset = 0;

        for (i = 0; i < 16; i = i + 1)
            check_register(i*4, 32'b0);

        // Final results
        $display("\n================================");
        $display("AXI REGISTER BANK TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "REGISTER BANK TEST FAILED");

        $finish;

    end

endmodule