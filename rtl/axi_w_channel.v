`timescale 1ns/1ps

module axi_w_channel (

    input wire clk,
    input wire reset,

    // AXI write data interface
    input wire [31:0] wdata,
    input wire [3:0] wstrb,
    input wire wvalid,
    output wire wready,

    // Internal controller interface
    input wire data_consume,
    output reg [31:0] stored_data,
    output reg [3:0] stored_strobe,
    output reg data_pending

);

    // Ready when data buffer is empty
    assign wready = !reset && !data_pending;

    always @(posedge clk) begin

        if (reset) begin

            stored_data <= 32'b0;
            stored_strobe <= 4'b0;
            data_pending <= 1'b0;

        end

        else begin

            // Capture write data
            if (wvalid && wready) begin

                stored_data <= wdata;
                stored_strobe <= wstrb;
                data_pending <= 1'b1;

            end

            // Release consumed data
            else if (data_consume &&
                     data_pending) begin

                data_pending <= 1'b0;

            end

        end

    end

endmodule