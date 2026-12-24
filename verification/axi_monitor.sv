`timescale 1ns/1ps

module axi_monitor (

    input logic clk,
    input logic reset,

    input logic [31:0] awaddr,
    input logic awvalid,
    input logic awready,

    input logic [31:0] wdata,
    input logic [3:0] wstrb,
    input logic wvalid,
    input logic wready,

    input logic [1:0] bresp,
    input logic bvalid,
    input logic bready,

    input logic [31:0] araddr,
    input logic arvalid,
    input logic arready,

    input logic [31:0] rdata,
    input logic [1:0] rresp,
    input logic rvalid,
    input logic rready

);

    integer log_file;

    initial begin

        log_file = $fopen(
            "simulation/axi_transactions.log",
            "w"
        );

        if (log_file == 0)
            $fatal(1, "Cannot open transaction log");

        $fdisplay(log_file,
            "AXI4-LITE TRANSACTION MONITOR");

    end

    always @(posedge clk) begin

        if (!reset) begin

            if (awvalid && awready)

                $fdisplay(log_file,
                    "[%0t] AW ADDRESS=%08h",
                    $time, awaddr);

            if (wvalid && wready)

                $fdisplay(log_file,
                    "[%0t] W DATA=%08h STRB=%04b",
                    $time, wdata, wstrb);

            if (bvalid && bready)

                $fdisplay(log_file,
                    "[%0t] B RESPONSE=%02b",
                    $time, bresp);

            if (arvalid && arready)

                $fdisplay(log_file,
                    "[%0t] AR ADDRESS=%08h",
                    $time, araddr);

            if (rvalid && rready)

                $fdisplay(log_file,
                    "[%0t] R DATA=%08h RESPONSE=%02b",
                    $time, rdata, rresp);

        end

    end

    final begin

        $fclose(log_file);

    end

endmodule