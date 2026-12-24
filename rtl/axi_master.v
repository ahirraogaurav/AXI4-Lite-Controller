`timescale 1ns/1ps

module axi_master (

    input wire clk,
    input wire reset,

    // Application write interface
    input wire write_start,
    input wire [31:0] write_address,
    input wire [31:0] write_data,
    input wire [3:0] write_strobe,

    output wire write_busy,
    output reg write_done,
    output reg [1:0] write_response,

    // Application read interface
    input wire read_start,
    input wire [31:0] read_address,

    output wire read_busy,
    output reg read_done,
    output reg [31:0] read_data,
    output reg [1:0] read_response,

    // AXI write address channel
    output reg [31:0] awaddr,
    output wire [2:0] awprot,
    output reg awvalid,
    input wire awready,

    // AXI write data channel
    output reg [31:0] wdata,
    output reg [3:0] wstrb,
    output reg wvalid,
    input wire wready,

    // AXI write response channel
    input wire [1:0] bresp,
    input wire bvalid,
    output wire bready,

    // AXI read address channel
    output reg [31:0] araddr,
    output wire [2:0] arprot,
    output reg arvalid,
    input wire arready,

    // AXI read data channel
    input wire [31:0] rdata,
    input wire [1:0] rresp,
    input wire rvalid,
    output wire rready

);

    // Write FSM states
    localparam W_IDLE = 2'd0;
    localparam W_SEND = 2'd1;
    localparam W_RESP = 2'd2;

    // Read FSM states
    localparam R_IDLE = 2'd0;
    localparam R_SEND = 2'd1;
    localparam R_RESP = 2'd2;

    reg [1:0] write_state;
    reg [1:0] read_state;

    assign awprot = 3'b000;
    assign arprot = 3'b000;

    assign write_busy = (write_state != W_IDLE);
    assign read_busy = (read_state != R_IDLE);

    assign bready = !reset &&
                    (write_state == W_RESP);

    assign rready = !reset &&
                    (read_state == R_RESP);

    // =====================================
    // WRITE CONTROLLER
    // =====================================

    always @(posedge clk) begin

        if (reset) begin

            write_state <= W_IDLE;

            awaddr <= 32'b0;
            awvalid <= 1'b0;

            wdata <= 32'b0;
            wstrb <= 4'b0;
            wvalid <= 1'b0;

            write_done <= 1'b0;
            write_response <= 2'b00;

        end

        else begin

            write_done <= 1'b0;

            case (write_state)

                W_IDLE: begin

                    if (write_start) begin

                        awaddr <= write_address;
                        wdata <= write_data;
                        wstrb <= write_strobe;

                        awvalid <= 1'b1;
                        wvalid <= 1'b1;

                        write_state <= W_SEND;

                    end

                end

                W_SEND: begin

                    // Independent AW handshake
                    if (awvalid && awready)
                        awvalid <= 1'b0;

                    // Independent W handshake
                    if (wvalid && wready)
                        wvalid <= 1'b0;

                    // Wait until both transfers finish
                    if ((!awvalid || awready) &&
                        (!wvalid || wready)) begin

                        write_state <= W_RESP;

                    end

                end

                W_RESP: begin

                    if (bvalid && bready) begin

                        write_response <= bresp;
                        write_done <= 1'b1;

                        write_state <= W_IDLE;

                    end

                end

                default: begin

                    write_state <= W_IDLE;
                    awvalid <= 1'b0;
                    wvalid <= 1'b0;

                end

            endcase

        end

    end

    // =====================================
    // READ CONTROLLER
    // =====================================

    always @(posedge clk) begin

        if (reset) begin

            read_state <= R_IDLE;

            araddr <= 32'b0;
            arvalid <= 1'b0;

            read_done <= 1'b0;
            read_data <= 32'b0;
            read_response <= 2'b00;

        end

        else begin

            read_done <= 1'b0;

            case (read_state)

                R_IDLE: begin

                    if (read_start) begin

                        araddr <= read_address;
                        arvalid <= 1'b1;

                        read_state <= R_SEND;

                    end

                end

                R_SEND: begin

                    if (arvalid && arready) begin

                        arvalid <= 1'b0;
                        read_state <= R_RESP;

                    end

                end

                R_RESP: begin

                    if (rvalid && rready) begin

                        read_data <= rdata;
                        read_response <= rresp;

                        read_done <= 1'b1;
                        read_state <= R_IDLE;

                    end

                end

                default: begin

                    read_state <= R_IDLE;
                    arvalid <= 1'b0;

                end

            endcase

        end

    end

endmodule