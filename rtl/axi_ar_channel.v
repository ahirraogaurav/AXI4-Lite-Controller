`timescale 1ns/1ps

module axi_ar_channel (

    input wire clk,
    input wire reset,

    // AXI read address interface
    input wire [31:0] araddr,
    input wire [2:0] arprot,
    input wire arvalid,
    output wire arready,

    // Internal controller interface
    input wire address_consume,
    output reg [31:0] stored_address,
    output reg [2:0] stored_protection,
    output reg address_pending

);

    // Ready when address buffer is empty
    assign arready = !reset && !address_pending;

    always @(posedge clk) begin

        if (reset) begin

            stored_address <= 32'b0;
            stored_protection <= 3'b0;
            address_pending <= 1'b0;

        end

        else begin

            // Capture read address
            if (arvalid && arready) begin

                stored_address <= araddr;
                stored_protection <= arprot;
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