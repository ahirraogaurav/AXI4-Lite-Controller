`timescale 1ns/1ps

module axi_random_tb;

    logic clk = 0;
    logic reset;

    logic [31:0] awaddr;
    logic [2:0] awprot;
    logic awvalid;
    wire awready;

    logic [31:0] wdata;
    logic [3:0] wstrb;
    logic wvalid;
    wire wready;

    wire [1:0] bresp;
    wire bvalid;
    logic bready;

    logic [31:0] araddr;
    logic [2:0] arprot;
    logic arvalid;
    wire arready;

    wire [31:0] rdata;
    wire [1:0] rresp;
    wire rvalid;
    logic rready;

    // DUT and verification modules

    axi_slave dut (.*);

    axi_protocol_checker protocol_checker (.*);

    axi_monitor monitor (.*);

    always #5 clk = ~clk;

    // Independent reference memory

    logic [31:0] reference_memory [0:15];

    // Verification counters

    integer passed = 0;
    integer failed = 0;

    integer write_count = 0;
    integer read_count = 0;

    // Functional coverage counters

    integer address_hits [0:15];
    integer strobe_hits [0:15];
    integer order_hits [0:2];
    integer b_delay_hits [0:7];
    integer r_delay_hits [0:7];

    integer valid_writes = 0;
    integer invalid_writes = 0;

    integer valid_reads = 0;
    integer invalid_reads = 0;

    integer address_covered = 0;
    integer strobe_covered = 0;
    integer order_covered = 0;
    integer b_delay_covered = 0;
    integer r_delay_covered = 0;

    integer i;
    integer seed;
    integer random_init;

    logic [31:0] random_address;
    logic [31:0] random_data;
    logic [3:0] random_strobe;

    integer random_order;
    integer random_delay;

    // Global simulation timeout

    initial begin
        #1000000;
        $fatal(1, "RANDOM TEST TIMEOUT");
    end

    // Verification task

    task automatic check(
        input logic condition,
        input string message
    );

        if (condition === 1'b1)
            passed = passed + 1;

        else begin
            failed = failed + 1;

            $error(
                "FAIL: %s at %0t",
                message,
                $time
            );
        end

    endtask

    // Independent address validation

    function automatic logic valid_address(
        input logic [31:0] address
    );

        return (
            address <= 32'h3C &&
            address % 4 == 0
        );

    endfunction

    // Generate valid and invalid addresses

    function automatic logic [31:0] get_address();

        integer selection;

        selection = $urandom_range(0, 9);

        case (selection)

            0:
                return 32'h40 +
                    4 * $urandom_range(0, 15);

            1:
                return 4 * $urandom_range(0, 15)
                    + $urandom_range(1, 3);

            default:
                return 4 * $urandom_range(0, 15);

        endcase

    endfunction

    // =====================================
    // WRITE ADDRESS DRIVER
    // =====================================

    task automatic send_aw(
        input logic [31:0] address
    );

        @(negedge clk);

        awaddr = address;
        awvalid = 1;

        @(posedge clk);

        while (awready !== 1'b1)
            @(posedge clk);

        @(negedge clk);

        awvalid = 0;

    endtask

    // =====================================
    // WRITE DATA DRIVER
    // =====================================

    task automatic send_w(
        input logic [31:0] data,
        input logic [3:0] strobe
    );

        @(negedge clk);

        wdata = data;
        wstrb = strobe;
        wvalid = 1;

        @(posedge clk);

        while (wready !== 1'b1)
            @(posedge clk);

        @(negedge clk);

        wvalid = 0;

    endtask

    // =====================================
    // RANDOMIZED WRITE TRANSACTION
    // =====================================

    task automatic random_write(

        input logic [31:0] address,
        input logic [31:0] data,
        input logic [3:0] strobe,
        input integer arrival_order,
        input integer response_delay

    );

        logic [1:0] expected_response;

        integer byte_index;
        integer register_index;

        // Calculate expected response

        if (valid_address(address))
            expected_response = 2'b00;
        else
            expected_response = 2'b10;

        // Random AW/W arrival pattern

        case (arrival_order)

            0: begin

                // Simultaneous arrival

                fork
                    send_aw(address);
                    send_w(data, strobe);
                join

            end

            1: begin

                // Address first

                send_aw(address);

                repeat ($urandom_range(1, 5))
                    @(negedge clk);

                send_w(data, strobe);

            end

            2: begin

                // Data first

                send_w(data, strobe);

                repeat ($urandom_range(1, 5))
                    @(negedge clk);

                send_aw(address);

            end

        endcase

        // Wait for response

        @(negedge clk);

        while (bvalid !== 1'b1)
            @(negedge clk);

        // Random backpressure

        repeat (response_delay)
            @(negedge clk);

        check(
            bvalid === 1'b1,
            "Write response remains valid"
        );

        check(
            bresp === expected_response,
            "Write response matches reference"
        );

        // Update independent reference memory

        if (valid_address(address)) begin

            register_index = address / 4;

            for (
                byte_index = 0;
                byte_index < 4;
                byte_index = byte_index + 1
            ) begin

                if (strobe[byte_index])

                    reference_memory[register_index]
                        [byte_index*8 +: 8] =
                    data[byte_index*8 +: 8];

            end

            valid_writes = valid_writes + 1;

            address_hits[register_index] =
                address_hits[register_index] + 1;

        end

        else
            invalid_writes = invalid_writes + 1;

        // Update coverage counters

        strobe_hits[strobe] =
            strobe_hits[strobe] + 1;

        order_hits[arrival_order] =
            order_hits[arrival_order] + 1;

        b_delay_hits[response_delay] =
            b_delay_hits[response_delay] + 1;

        // Complete response handshake

        bready = 1;

        @(posedge clk);
        @(negedge clk);

        bready = 0;

        write_count = write_count + 1;

    endtask

    // =====================================
    // RANDOMIZED READ TRANSACTION
    // =====================================

    task automatic random_read(

        input logic [31:0] address,
        input integer response_delay

    );

        logic [31:0] expected_data;
        logic [1:0] expected_response;

        if (valid_address(address)) begin

            expected_data =
                reference_memory[address / 4];

            expected_response = 2'b00;

            valid_reads = valid_reads + 1;

        end

        else begin

            expected_data = 32'b0;
            expected_response = 2'b10;

            invalid_reads = invalid_reads + 1;

        end

        // Send read address

        @(negedge clk);

        araddr = address;
        arvalid = 1;

        @(posedge clk);

        while (arready !== 1'b1)
            @(posedge clk);

        @(negedge clk);

        arvalid = 0;

        // Wait for read response

        @(negedge clk);

        while (rvalid !== 1'b1)
            @(negedge clk);

        repeat (response_delay)
            @(negedge clk);

        // Scoreboard comparisons

        check(
            rvalid === 1'b1,
            "Read response remains valid"
        );

        check(
            rdata === expected_data,
            $sformatf(
                "Address=%08h Expected=%08h Actual=%08h",
                address,
                expected_data,
                rdata
            )
        );

        check(
            rresp === expected_response,
            "Read response matches reference"
        );

        r_delay_hits[response_delay] =
            r_delay_hits[response_delay] + 1;

        // Complete response handshake

        rready = 1;

        @(posedge clk);
        @(negedge clk);

        rready = 0;

        read_count = read_count + 1;

    endtask

    // =====================================
    // MAIN VERIFICATION PROCESS
    // =====================================

    initial begin

        $dumpfile("simulation/axi_random.vcd");
        $dumpvars(0, axi_random_tb);

        if (!$value$plusargs("SEED=%d", seed))
            seed = 2027;

        $display("Random seed: %0d", seed);

        random_init = $urandom(seed);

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

        // Initialize reference and coverage

        for (i = 0; i < 16; i = i + 1) begin

            reference_memory[i] = 0;
            address_hits[i] = 0;
            strobe_hits[i] = 0;

        end

        for (i = 0; i < 3; i = i + 1)
            order_hits[i] = 0;

        for (i = 0; i < 8; i = i + 1) begin

            b_delay_hits[i] = 0;
            r_delay_hits[i] = 0;

        end

        repeat (2) @(posedge clk);

        @(negedge clk);

        reset = 0;

        // =================================
        // 500 RANDOM WRITES AND READS
        // =================================

        for (i = 0; i < 500; i = i + 1) begin

            random_address = get_address();
            random_data = $urandom;
            random_strobe = $urandom_range(0, 15);

            random_order = $urandom_range(0, 2);
            random_delay = $urandom_range(0, 7);

            random_write(

                random_address,
                random_data,
                random_strobe,
                random_order,
                random_delay

            );

            random_read(

                get_address(),
                $urandom_range(0, 7)

            );

            if ((i + 1) % 50 == 0)

                $display(
                    "Completed %0d/500 iterations",
                    i + 1
                );

        end

        // =================================
        // FINAL MEMORY VERIFICATION
        // =================================

        $display("\n--- FINAL MEMORY CHECK ---");

        for (i = 0; i < 16; i = i + 1)

            random_read(i * 4, 0);

        // =================================
        // FUNCTIONAL COVERAGE
        // =================================

        for (i = 0; i < 16; i = i + 1) begin

            if (address_hits[i] > 0)
                address_covered = address_covered + 1;

            if (strobe_hits[i] > 0)
                strobe_covered = strobe_covered + 1;

        end

        for (i = 0; i < 3; i = i + 1)

            if (order_hits[i] > 0)
                order_covered = order_covered + 1;

        for (i = 0; i < 8; i = i + 1) begin

            if (b_delay_hits[i] > 0)
                b_delay_covered = b_delay_covered + 1;

            if (r_delay_hits[i] > 0)
                r_delay_covered = r_delay_covered + 1;

        end

        // Verify completed transfer counts

        check(
            protocol_checker.aw_count == write_count,
            "AW transaction count matches"
        );

        check(
            protocol_checker.w_count == write_count,
            "W transaction count matches"
        );

        check(
            protocol_checker.b_count == write_count,
            "B transaction count matches"
        );

        check(
            protocol_checker.ar_count == read_count,
            "AR transaction count matches"
        );

        check(
            protocol_checker.r_count == read_count,
            "R transaction count matches"
        );

        // =================================
        // FINAL REPORT
        // =================================

        $display("\n================================");
        $display("RANDOMIZED VERIFICATION RESULTS");
        $display("================================");

        $display("Write transactions : %0d",
            write_count);

        $display("Read transactions  : %0d",
            read_count);

        $display("Valid writes       : %0d",
            valid_writes);

        $display("Invalid writes     : %0d",
            invalid_writes);

        $display("Valid reads        : %0d",
            valid_reads);

        $display("Invalid reads      : %0d",
            invalid_reads);

        $display("Passed checks      : %0d", passed);
        $display("Failed checks      : %0d", failed);

        $display("\n================================");
        $display("FUNCTIONAL COVERAGE");
        $display("================================");

        $display("Register addresses : %0d/16",
            address_covered);

        $display("WSTRB combinations : %0d/16",
            strobe_covered);

        $display("AW/W arrival modes : %0d/3",
            order_covered);

        $display("B response delays  : %0d/8",
            b_delay_covered);

        $display("R response delays  : %0d/8",
            r_delay_covered);

        $display("Coverage           : %0.2f%%",

            100.0 * (
                address_covered +
                strobe_covered +
                order_covered +
                b_delay_covered +
                r_delay_covered
            ) / 51.0

        );

        protocol_checker.report();

        if (failed != 0)
            $fatal(1, "RANDOMIZED TEST FAILED");

        $display("\nALL RANDOMIZED CHECKS PASSED");

        $finish;

    end

endmodule