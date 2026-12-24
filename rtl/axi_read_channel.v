`timescale 1ns/1ps

module axi_read_channel (

    input wire reset,

    input wire address_pending,
    input wire response_ready,

    output wire address_consume,
    output wire response_generate

);

    wire execute_read;

    assign execute_read =
        !reset &&
        address_pending &&
        response_ready;

    assign address_consume = execute_read;
    assign response_generate = execute_read;

endmodule