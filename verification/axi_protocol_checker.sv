`timescale 1ns/1ps

module axi_protocol_checker (

    input logic clk,
    input logic reset,

    input logic [31:0] awaddr,
    input logic [2:0] awprot,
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
    input logic [2:0] arprot,
    input logic arvalid,
    input logic arready,

    input logic [31:0] rdata,
    input logic [1:0] rresp,
    input logic rvalid,
    input logic rready

);

    // Previous cycle stall conditions

    logic aw_stalled;
    logic w_stalled;
    logic b_stalled;
    logic ar_stalled;
    logic r_stalled;

    // Previous cycle payloads

    logic [31:0] previous_awaddr;
    logic [2:0] previous_awprot;

    logic [31:0] previous_wdata;
    logic [3:0] previous_wstrb;

    logic [1:0] previous_bresp;

    logic [31:0] previous_araddr;
    logic [2:0] previous_arprot;

    logic [31:0] previous_rdata;
    logic [1:0] previous_rresp;

    // Verification counters

    integer checks = 0;
    integer errors = 0;

    // Transaction counters

    integer aw_count = 0;
    integer w_count = 0;
    integer b_count = 0;
    integer ar_count = 0;
    integer r_count = 0;

    // Immediate assertion task

    task automatic verify(
        input logic condition,
        input string message
    );

        checks = checks + 1;

        assert (condition === 1'b1)
        else begin

            errors = errors + 1;

            $error(
                "PROTOCOL ERROR: %s at %0t",
                message,
                $time
            );

        end

    endtask

    always @(posedge clk) begin

        if (reset) begin

            aw_stalled <= 0;
            w_stalled <= 0;
            b_stalled <= 0;
            ar_stalled <= 0;
            r_stalled <= 0;

            previous_awaddr <= 0;
            previous_awprot <= 0;

            previous_wdata <= 0;
            previous_wstrb <= 0;

            previous_bresp <= 0;

            previous_araddr <= 0;
            previous_arprot <= 0;

            previous_rdata <= 0;
            previous_rresp <= 0;

            aw_count = 0;
            w_count = 0;
            b_count = 0;
            ar_count = 0;
            r_count = 0;

        end

        else begin

            // AW channel stability

            if (aw_stalled) begin

                verify(awvalid,
                    "AWVALID dropped during stall");

                verify(awaddr === previous_awaddr,
                    "AWADDR changed during stall");

                verify(awprot === previous_awprot,
                    "AWPROT changed during stall");

            end

            // W channel stability

            if (w_stalled) begin

                verify(wvalid,
                    "WVALID dropped during stall");

                verify(wdata === previous_wdata,
                    "WDATA changed during stall");

                verify(wstrb === previous_wstrb,
                    "WSTRB changed during stall");

            end

            // B channel stability

            if (b_stalled) begin

                verify(bvalid,
                    "BVALID dropped during stall");

                verify(bresp === previous_bresp,
                    "BRESP changed during stall");

            end

            // AR channel stability

            if (ar_stalled) begin

                verify(arvalid,
                    "ARVALID dropped during stall");

                verify(araddr === previous_araddr,
                    "ARADDR changed during stall");

                verify(arprot === previous_arprot,
                    "ARPROT changed during stall");

            end

            // R channel stability

            if (r_stalled) begin

                verify(rvalid,
                    "RVALID dropped during stall");

                verify(rdata === previous_rdata,
                    "RDATA changed during stall");

                verify(rresp === previous_rresp,
                    "RRESP changed during stall");

            end

            // Write response ordering

            if (bvalid) begin

                verify(aw_count > b_count,
                    "Write response without address");

                verify(w_count > b_count,
                    "Write response without data");

            end

            // Read response ordering

            if (rvalid) begin

                verify(ar_count > r_count,
                    "Read response without address");

            end

            // Count completed handshakes

            if (awvalid && awready)
                aw_count = aw_count + 1;

            if (wvalid && wready)
                w_count = w_count + 1;

            if (bvalid && bready)
                b_count = b_count + 1;

            if (arvalid && arready)
                ar_count = ar_count + 1;

            if (rvalid && rready)
                r_count = r_count + 1;

            // Save current stall conditions

            aw_stalled <= awvalid && !awready;
            w_stalled <= wvalid && !wready;
            b_stalled <= bvalid && !bready;
            ar_stalled <= arvalid && !arready;
            r_stalled <= rvalid && !rready;

            // Save current payloads

            previous_awaddr <= awaddr;
            previous_awprot <= awprot;

            previous_wdata <= wdata;
            previous_wstrb <= wstrb;

            previous_bresp <= bresp;

            previous_araddr <= araddr;
            previous_arprot <= arprot;

            previous_rdata <= rdata;
            previous_rresp <= rresp;

        end

    end

    task report;

        $display("\n================================");
        $display("AXI PROTOCOL VERIFICATION");
        $display("================================");

        $display("Protocol checks : %0d", checks);
        $display("Protocol errors : %0d", errors);

        $display("AW transfers    : %0d", aw_count);
        $display("W transfers     : %0d", w_count);
        $display("B transfers     : %0d", b_count);
        $display("AR transfers    : %0d", ar_count);
        $display("R transfers     : %0d", r_count);

        $display("================================");

        if (errors == 0)
            $display("ALL PROTOCOL CHECKS PASSED");
        else
            $fatal(1, "AXI PROTOCOL FAILURE");

    endtask

endmodule