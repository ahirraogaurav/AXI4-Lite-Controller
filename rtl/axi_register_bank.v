`timescale 1ns/1ps

module axi_register_bank (

    input wire clk,
    input wire reset,

    // Write interface
    input wire write_enable,
    input wire [31:0] write_address,
    input wire [31:0] write_data,
    input wire [3:0] write_strobe,

    // Read interface
    input wire [31:0] read_address,
    output wire [31:0] read_data,

    // Address error signals
    output wire write_error,
    output wire read_error

);

    // 16 registers, each 32 bits wide
    reg [31:0] registers [0:15];

    integer i;
    integer byte_index;

    wire valid_write_address;
    wire valid_read_address;

    // Address validation
    assign valid_write_address =
        (write_address < 32'd64) &&
        (write_address[1:0] == 2'b00);

    assign valid_read_address =
        (read_address < 32'd64) &&
        (read_address[1:0] == 2'b00);

    // Address error detection
    assign write_error = !valid_write_address;
    assign read_error = !valid_read_address;

    // Synchronous reset and write
    always @(posedge clk) begin

        if (reset) begin

            for (i = 0; i < 16; i = i + 1)
                registers[i] <= 32'b0;

        end

        else if (write_enable &&
                 valid_write_address) begin

            for (byte_index = 0;
                 byte_index < 4;
                 byte_index = byte_index + 1) begin

                if (write_strobe[byte_index])

                    registers[write_address[5:2]]
                    [byte_index*8 +: 8]
                    <= write_data[byte_index*8 +: 8];

            end

        end

    end

    // Combinational read
    assign read_data = valid_read_address
        ? registers[read_address[5:2]]
        : 32'b0;

endmodule