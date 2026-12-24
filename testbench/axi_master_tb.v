`timescale 1ns/1ps

module axi_master_tb;

    reg clk = 0;
    reg reset;

    reg write_start;
    reg [31:0] write_address;
    reg [31:0] write_data;
    reg [3:0] write_strobe;

    wire write_busy;
    wire write_done;
    wire [1:0] write_response;

    reg read_start;
    reg [31:0] read_address;

    wire read_busy;
    wire read_done;
    wire [31:0] read_data;
    wire [1:0] read_response;

    wire [31:0] awaddr;
    wire [2:0] awprot;
    wire awvalid;
    reg awready;

    wire [31:0] wdata;
    wire [3:0] wstrb;
    wire wvalid;
    reg wready;

    reg [1:0] bresp;
    reg bvalid;
    wire bready;

    wire [31:0] araddr;
    wire [2:0] arprot;
    wire arvalid;
    reg arready;

    reg [31:0] rdata;
    reg [1:0] rresp;
    reg rvalid;
    wire rready;

    integer passed = 0;
    integer failed = 0;

    axi_master dut (.*);

    always #5 clk = ~clk;

    // Simulation timeout
    initial begin
        #100000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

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

    initial begin

        $dumpfile("simulation/axi_master.vcd");
        $dumpvars(0, axi_master_tb);

        reset = 1;

        write_start = 0;
        write_address = 0;
        write_data = 0;
        write_strobe = 0;

        read_start = 0;
        read_address = 0;

        awready = 0;
        wready = 0;

        bvalid = 0;
        bresp = 0;

        arready = 0;

        rvalid = 0;
        rdata = 0;
        rresp = 0;

        repeat (2) tick;

        // TEST 1: RESET

        $display("\n--- RESET TEST ---");

        check(!write_busy, "Write controller idle");
        check(!read_busy, "Read controller idle");
        check(!awvalid, "AWVALID cleared");
        check(!wvalid, "WVALID cleared");
        check(!arvalid, "ARVALID cleared");
        check(!bready, "BREADY cleared");
        check(!rready, "RREADY cleared");
        check(!write_done, "Write done cleared");
        check(!read_done, "Read done cleared");

        @(negedge clk);
        reset = 0;

        // TEST 2: ADDRESS FIRST WRITE

        $display("\n--- ADDRESS FIRST WRITE ---");

        @(negedge clk);

        write_address = 32'h04;
        write_data = 32'h12345678;
        write_strobe = 4'b1111;
        write_start = 1;

        tick;

        check(write_busy, "Write controller busy");
        check(awvalid, "AWVALID asserted");
        check(wvalid, "WVALID asserted");
        check(awaddr == 32'h04, "Correct address");
        check(wdata == 32'h12345678, "Correct data");
        check(wstrb == 4'b1111, "Correct strobe");

        @(negedge clk);

        write_start = 0;
        awready = 1;

        tick;

        check(!awvalid, "Address accepted");
        check(wvalid, "Data still pending");
        check(!bready, "Waiting for data handshake");

        // Change application inputs while busy

        @(negedge clk);

        awready = 0;
        write_address = 32'hFFFFFFFF;
        write_data = 32'hFFFFFFFF;
        write_strobe = 0;

        repeat (3) tick;

        check(wvalid, "WVALID held during stall");
        check(wdata == 32'h12345678,
              "Write data remains stable");
        check(wstrb == 4'b1111,
              "Write strobe remains stable");

        @(negedge clk);
        wready = 1;

        tick;

        check(!wvalid, "Data accepted");
        check(bready, "Ready for write response");

        @(negedge clk);

        wready = 0;
        bvalid = 1;
        bresp = 2'b00;

        tick;

        check(write_done, "Write completed");
        check(!write_busy, "Write controller released");
        check(write_response == 2'b00,
              "OKAY response captured");

        @(negedge clk);
        bvalid = 0;

        tick;

        check(!write_done, "Write done is one cycle");

        // TEST 3: DATA FIRST WRITE

        $display("\n--- DATA FIRST WRITE ---");

        @(negedge clk);

        write_start = 1;
        write_address = 32'h08;
        write_data = 32'hAABBCCDD;
        write_strobe = 4'b0101;

        tick;

        @(negedge clk);

        write_start = 0;
        wready = 1;

        tick;

        check(!wvalid, "Data accepted first");
        check(awvalid, "Address still pending");
        check(awaddr == 32'h08, "Correct pending address");

        @(negedge clk);

        wready = 0;
        write_address = 32'h40;

        repeat (3) tick;

        check(awvalid, "AWVALID held during stall");
        check(awaddr == 32'h08,
              "Pending address remains stable");

        @(negedge clk);
        awready = 1;

        tick;

        check(!awvalid, "Pending address accepted");
        check(bready, "Ready after both handshakes");

        @(negedge clk);

        awready = 0;
        bvalid = 1;
        bresp = 2'b10;

        tick;

        check(write_done, "Error write completed");
        check(write_response == 2'b10,
              "SLVERR response captured");

        @(negedge clk);
        bvalid = 0;

        // TEST 4: READ ADDRESS BACKPRESSURE

        $display("\n--- READ TEST ---");

        @(negedge clk);

        read_start = 1;
        read_address = 32'h0C;

        tick;

        check(read_busy, "Read controller busy");
        check(arvalid, "ARVALID asserted");
        check(araddr == 32'h0C, "Correct read address");

        @(negedge clk);

        read_start = 0;
        read_address = 32'hFFFFFFFF;

        repeat (3) tick;

        check(arvalid, "ARVALID held during stall");
        check(araddr == 32'h0C,
              "Read address remains stable");
        check(!rready, "Waiting for address handshake");

        @(negedge clk);
        arready = 1;

        tick;

        check(!arvalid, "Read address accepted");
        check(rready, "Ready for read response");

        @(negedge clk);

        arready = 0;
        rvalid = 1;
        rdata = 32'hCAFEBABE;
        rresp = 2'b00;

        tick;

        check(read_done, "Read completed");
        check(!read_busy, "Read controller released");
        check(read_data == 32'hCAFEBABE,
              "Correct read data captured");
        check(read_response == 2'b00,
              "Correct read response");

        @(negedge clk);
        rvalid = 0;

        tick;

        check(!read_done, "Read done is one cycle");

        // TEST 5: CONCURRENT READ AND WRITE

        $display("\n--- CONCURRENT TEST ---");

        @(negedge clk);

        write_start = 1;
        write_address = 32'h10;
        write_data = 32'hDEADBEEF;
        write_strobe = 4'b1111;

        read_start = 1;
        read_address = 32'h40;

        tick;

        check(write_busy && read_busy,
              "Both controllers active");

        check(awvalid && wvalid && arvalid,
              "All request channels active");

        @(negedge clk);

        write_start = 0;
        read_start = 0;

        awready = 1;
        wready = 1;
        arready = 1;

        tick;

        check(!awvalid && !wvalid && !arvalid,
              "All requests accepted");

        check(bready && rready,
              "Both response channels ready");

        @(negedge clk);

        awready = 0;
        wready = 0;
        arready = 0;

        bvalid = 1;
        bresp = 2'b00;

        rvalid = 1;
        rdata = 32'b0;
        rresp = 2'b10;

        tick;

        check(write_done && read_done,
              "Both transactions completed");

        check(write_response == 2'b00,
              "Concurrent write successful");

        check(read_response == 2'b10,
              "Read error captured");

        check(read_data == 32'b0,
              "Error read data captured");

        @(negedge clk);

        bvalid = 0;
        rvalid = 0;

        // TEST 6: RESET DURING TRANSACTIONS

        $display("\n--- ACTIVE RESET TEST ---");

        @(negedge clk);

        write_start = 1;
        read_start = 1;

        tick;

        check(write_busy && read_busy,
              "Transactions active before reset");

        @(negedge clk);

        reset = 1;
        write_start = 0;
        read_start = 0;

        tick;

        check(!write_busy && !read_busy,
              "Reset clears both controllers");

        check(!awvalid && !wvalid && !arvalid,
              "Reset clears request signals");

        check(!bready && !rready,
              "Reset clears response ready");

        check(!write_done && !read_done,
              "Reset clears completion signals");

        // FINAL RESULTS

        $display("\n================================");
        $display("AXI MASTER TEST RESULTS");
        $display("================================");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("Total : %0d", passed + failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "AXI MASTER TEST FAILED");

        $finish;

    end

endmodule