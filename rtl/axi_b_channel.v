`timescale 1ns/1ps

module axi_b_channel (

    input wire clk,
    input wire reset,

    // Internal controller interface
    input wire response_generate,
    input wire response_error,
    output wire response_ready,

    // AXI write response interface
    output reg [1:0] bresp,
    output reg bvalid,
    input wire bready

);

    localparam OKAY   = 2'b00;
    localparam SLVERR = 2'b10;

    // Ready to generate a new response
    assign response_ready = !reset && !bvalid;

    always @(posedge clk) begin

        if (reset) begin

            bresp <= OKAY;
            bvalid <= 1'b0;

        end

        else begin

            // Generate a new response
            if (response_generate &&
                response_ready) begin

                bresp <= response_error
                    ? SLVERR : OKAY;

                bvalid <= 1'b1;

            end

            // Master accepts response
            else if (bvalid && bready) begin

                bvalid <= 1'b0;

            end

        end

    end

endmodule