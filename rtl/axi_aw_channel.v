`timescale 1ns/1ps

module axi_aw_channel (

    input wire clk,
    input wire reset,

    // AXI write address interface
    input wire [31:0] awaddr,
    input wire [2:0] awprot,
    input wire awvalid,
    output wire awready,

    // Internal controller interface
    input wire address_consume,
    output reg [31:0] stored_address,
    output reg [2:0] stored_protection,
    output reg address_pending

);

    // Ready when address buffer is empty
    assign awready = !reset && !address_pending;

    always @(posedge clk) begin

        if (reset) begin

            stored_address <= 32'b0;
            stored_protection <= 3'b0;
            address_pending <= 1'b0;

        end

        else begin

            // Accept new address
            if (awvalid && awready) begin

                stored_address <= awaddr;
                stored_protection <= awprot;
                address_pending <= 1'b1;

            end

            // Release consumed address
            else if (address_consume &&
                     address_pending) begin

                address_pending <= 1'b0;

            end

        end

    end

endmodule