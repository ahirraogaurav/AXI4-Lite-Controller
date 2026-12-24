`timescale 1ns/1ps

module axi_write_channel (

    input wire reset,

    input wire address_pending,
    input wire data_pending,
    input wire response_ready,

    output wire address_consume,
    output wire data_consume,
    output wire write_enable,
    output wire response_generate

);

    wire execute_write;

    assign execute_write =
        !reset &&
        address_pending &&
        data_pending &&
        response_ready;

    assign address_consume = execute_write;
    assign data_consume = execute_write;
    assign write_enable = execute_write;
    assign response_generate = execute_write;

endmodule