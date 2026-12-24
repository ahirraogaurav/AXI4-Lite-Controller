`timescale 1ns/1ps

module axi_verification_tb;

    reg clk;
    reg reset;

    reg [31:0] awaddr;
    reg [2:0] awprot;
    reg awvalid;
    wire awready;

    reg [31:0] wdata;
    reg [3:0] wstrb;
    reg wvalid;
    wire wready;

    wire [1:0] bresp;
    wire bvalid;
    reg bready;

    reg [31:0] araddr;
    reg [2:0] arprot;
    reg arvalid;
    wire arready;

    wire [31:0] rdata;
    wire [1:0] rresp;
    wire rvalid;
    reg rready;

    integer passed;
    integer failed;
    integer i;

    axi_slave dut (

        .clk(clk),
        .reset(reset),

        .awaddr(awaddr),
        .awprot(awprot),
        .awvalid(awvalid),
        .awready(awready),

        .wdata(wdata),
        .wstrb(wstrb),
        .wvalid(wvalid),
        .wready(wready),

        .bresp(bresp),
        .bvalid(bvalid),
        .bready(bready),

        .araddr(araddr),
        .arprot(arprot),
        .arvalid(arvalid),
        .arready(arready),

        .rdata(rdata),
        .rresp(rresp),
        .rvalid(rvalid),
        .rready(rready)

    );
    axi_protocol_checker protocol_checker (.*);

    axi_monitor monitor (.*);

    initial clk = 0;
    always #5 clk = ~clk;

    // Global simulation timeout

    initial begin
        #100000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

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

    // Send write address

    task send_aw;
        input [31:0] address;

        begin
            @(negedge clk);
            awaddr = address;
            awvalid = 1;

            @(posedge clk);
            while (awready !== 1'b1)
                @(posedge clk);

            @(negedge clk);
            awvalid = 0;
        end
    endtask

    // Send write data

    task send_w;
        input [31:0] data;
        input [3:0] strobe;

        begin
            @(negedge clk);
            wdata = data;
            wstrb = strobe;
            wvalid = 1;

            @(posedge clk);
            while (wready !== 1'b1)
                @(posedge clk);

            @(negedge clk);
            wvalid = 0;
        end
    endtask

    // Receive write response

    task receive_b;
        input [1:0] expected_response;

        begin
            @(negedge clk);
            while (bvalid !== 1'b1)
                @(negedge clk);

            check(bresp === expected_response,
                  "Correct write response");

            bready = 1;

            @(posedge clk);
            @(negedge clk);
            bready = 0;
        end
    endtask

    // Complete AXI write

    task axi_write;
        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;
        input [1:0] expected_response;

        begin
            fork
                send_aw(address);
                send_w(data, strobe);
            join

            receive_b(expected_response);
        end
    endtask

    // Send read address

    task send_ar;
        input [31:0] address;

        begin
            @(negedge clk);
            araddr = address;
            arvalid = 1;

            @(posedge clk);
            while (arready !== 1'b1)
                @(posedge clk);

            @(negedge clk);
            arvalid = 0;
        end
    endtask

    // Receive read response

    task receive_r;
        input [31:0] expected_data;
        input [1:0] expected_response;

        begin
            @(negedge clk);
            while (rvalid !== 1'b1)
                @(negedge clk);

            check(rdata === expected_data,
                  "Correct read data");

            check(rresp === expected_response,
                  "Correct read response");

            rready = 1;

            @(posedge clk);
            @(negedge clk);
            rready = 0;
        end
    endtask

    // Complete AXI read

    task axi_read;
        input [31:0] address;
        input [31:0] expected_data;
        input [1:0] expected_response;

        begin
            send_ar(address);
            receive_r(expected_data,
                      expected_response);
        end
    endtask

    initial begin

        $dumpfile("simulation/axi_verification.vcd");
        $dumpvars(0, axi_verification_tb);

        passed = 0;
        failed = 0;

        reset = 1;

        awaddr = 0;
        awprot = 0;
        awvalid = 0;

        wdata = 0;
        wstrb = 0;
        wvalid = 0;

        bready = 0;

        araddr = 0;
        arprot = 0;
        arvalid = 0;

        rready = 0;

        repeat (2) @(posedge clk);
        #1;

        check(bvalid == 0,
              "BVALID cleared during reset");

        check(rvalid == 0,
              "RVALID cleared during reset");

        @(negedge clk);
        reset = 0;

        // Test 1: Reset register values

        $display("\n--- RESET REGISTER TEST ---");

        for (i = 0; i < 16; i = i + 1)
            axi_read(i*4, 32'b0, 2'b00);

        // Test 2: Write all registers

        $display("\n--- FULL WRITE TEST ---");

        for (i = 0; i < 16; i = i + 1)
            axi_write(
                i*4,
                32'hA0000000 + i,
                4'b1111,
                2'b00
            );

        // Test 3: Read all registers

        $display("\n--- FULL READ TEST ---");

        for (i = 0; i < 16; i = i + 1)
            axi_read(
                i*4,
                32'hA0000000 + i,
                2'b00
            );

        // Test 4: Address arrives first

        $display("\n--- ADDRESS FIRST TEST ---");

        send_aw(32'h04);

        repeat (4) @(negedge clk);

        check(bvalid == 0,
              "No response before write data");

        send_w(32'h12345678, 4'b1111);

        receive_b(2'b00);

        axi_read(
            32'h04,
            32'h12345678,
            2'b00
        );

        // Test 5: Data arrives first

        $display("\n--- DATA FIRST TEST ---");

        send_w(32'hDEADBEEF, 4'b1111);

        repeat (4) @(negedge clk);

        check(bvalid == 0,
              "No response before write address");

        send_aw(32'h08);

        receive_b(2'b00);

        axi_read(
            32'h08,
            32'hDEADBEEF,
            2'b00
        );

        // Test 6: Partial byte write

        $display("\n--- WSTRB TEST ---");

        axi_write(
            32'h00,
            32'h11223344,
            4'b1111,
            2'b00
        );

        axi_write(
            32'h00,
            32'hAABBCCDD,
            4'b0101,
            2'b00
        );

        axi_read(
            32'h00,
            32'h11BB33DD,
            2'b00
        );

        // Test 7: Zero strobe

        axi_write(
            32'h00,
            32'hFFFFFFFF,
            4'b0000,
            2'b00
        );

        axi_read(
            32'h00,
            32'h11BB33DD,
            2'b00
        );

        // Test 8: Invalid addresses

        $display("\n--- INVALID ADDRESS TEST ---");

        axi_write(
            32'h40,
            32'hFFFFFFFF,
            4'b1111,
            2'b10
        );

        axi_write(
            32'h01,
            32'hFFFFFFFF,
            4'b1111,
            2'b10
        );

        axi_read(32'h40, 32'b0, 2'b10);
        axi_read(32'h01, 32'b0, 2'b10);

        axi_read(
            32'h00,
            32'h11BB33DD,
            2'b00
        );

        // Test 9: Write response backpressure

        $display("\n--- B BACKPRESSURE TEST ---");

        fork
            send_aw(32'h0C);
            send_w(32'hCAFEBABE, 4'b1111);
        join

        @(negedge clk);

        while (bvalid !== 1'b1)
            @(negedge clk);

        repeat (5) begin

            @(negedge clk);

            check(bvalid == 1,
                  "BVALID held under backpressure");

            check(bresp == 2'b00,
                  "BRESP stable under backpressure");

        end

        receive_b(2'b00);

        // Test 10: Read response backpressure

        $display("\n--- R BACKPRESSURE TEST ---");

        send_ar(32'h0C);

        @(negedge clk);

        while (rvalid !== 1'b1)
            @(negedge clk);

        repeat (5) begin

            @(negedge clk);

            check(rvalid == 1,
                  "RVALID held under backpressure");

            check(rdata == 32'hCAFEBABE,
                  "RDATA stable under backpressure");

            check(rresp == 2'b00,
                  "RRESP stable under backpressure");

        end

        receive_r(32'hCAFEBABE, 2'b00);

        // Test 11: Concurrent read and write

        $display("\n--- CONCURRENT ACCESS TEST ---");

        fork

            axi_write(
                32'h10,
                32'hABCDEF12,
                4'b1111,
                2'b00
            );

            axi_read(
                32'h0C,
                32'hCAFEBABE,
                2'b00
            );

        join

        axi_read(
            32'h10,
            32'hABCDEF12,
            2'b00
        );

        // Test 12: Reset after transactions

        $display("\n--- FINAL RESET TEST ---");

        @(negedge clk);
        reset = 1;

        repeat (2) @(posedge clk);
        #1;

        check(bvalid == 0,
              "Reset clears write response");

        check(rvalid == 0,
              "Reset clears read response");

        @(negedge clk);
        reset = 0;

        for (i = 0; i < 16; i = i + 1)
            axi_read(i*4, 32'b0, 2'b00);

        // Final results

        $display("\n================================");
        $display("AXI SLAVE INTEGRATION RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "AXI SLAVE TEST FAILED");
        protocol_checker.report();
        $finish;

    end

endmodule