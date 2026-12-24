`timescale 1ns/1ps

module axi_r_channel (

    input wire clk,
    input wire reset,

    // Internal controller interface
    input wire response_generate,
    input wire response_error,
    input wire [31:0] response_data,
    output wire response_ready,

    // AXI read data interface
    output reg [31:0] rdata,
    output reg [1:0] rresp,
    output reg rvalid,
    input wire rready

);

    localparam OKAY   = 2'b00;
    localparam SLVERR = 2'b10;

    // Ready when no response is pending
    assign response_ready = !reset && !rvalid;

    always @(posedge clk) begin

        if (reset) begin

            rdata <= 32'b0;
            rresp <= OKAY;
            rvalid <= 1'b0;

        end

        else begin

            // Generate read response
            if (response_generate &&
                response_ready) begin

                rdata <= response_error
                    ? 32'b0 : response_data;

                rresp <= response_error
                    ? SLVERR : OKAY;

                rvalid <= 1'b1;

            end

            // Master accepts read response
            else if (rvalid && rready) begin

                rvalid <= 1'b0;

            end

        end

    end

endmodule