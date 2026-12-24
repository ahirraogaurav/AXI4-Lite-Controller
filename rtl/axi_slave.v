`timescale 1ns/1ps

module axi_slave (

    input wire clk,
    input wire reset,

    // Write address channel
    input wire [31:0] awaddr,
    input wire [2:0] awprot,
    input wire awvalid,
    output wire awready,

    // Write data channel
    input wire [31:0] wdata,
    input wire [3:0] wstrb,
    input wire wvalid,
    output wire wready,

    // Write response channel
    output wire [1:0] bresp,
    output wire bvalid,
    input wire bready,

    // Read address channel
    input wire [31:0] araddr,
    input wire [2:0] arprot,
    input wire arvalid,
    output wire arready,

    // Read data channel
    output wire [31:0] rdata,
    output wire [1:0] rresp,
    output wire rvalid,
    input wire rready

);

    // Internal write signals

    wire [31:0] stored_write_address;
    wire [2:0] stored_write_protection;
    wire write_address_pending;
    wire write_address_consume;

    wire [31:0] stored_write_data;
    wire [3:0] stored_write_strobe;
    wire write_data_pending;
    wire write_data_consume;

    wire write_enable;
    wire write_error;

    wire write_response_ready;
    wire write_response_generate;

    // Internal read signals

    wire [31:0] stored_read_address;
    wire [2:0] stored_read_protection;
    wire read_address_pending;
    wire read_address_consume;

    wire [31:0] register_read_data;
    wire read_error;

    wire read_response_ready;
    wire read_response_generate;

    // Write address channel

    axi_aw_channel aw_channel (

        .clk(clk),
        .reset(reset),

        .awaddr(awaddr),
        .awprot(awprot),
        .awvalid(awvalid),
        .awready(awready),

        .address_consume(write_address_consume),
        .stored_address(stored_write_address),
        .stored_protection(stored_write_protection),
        .address_pending(write_address_pending)

    );

    // Write data channel

    axi_w_channel w_channel (

        .clk(clk),
        .reset(reset),

        .wdata(wdata),
        .wstrb(wstrb),
        .wvalid(wvalid),
        .wready(wready),

        .data_consume(write_data_consume),
        .stored_data(stored_write_data),
        .stored_strobe(stored_write_strobe),
        .data_pending(write_data_pending)

    );

    // Write controller

    axi_write_channel write_controller (

        .reset(reset),

        .address_pending(write_address_pending),
        .data_pending(write_data_pending),
        .response_ready(write_response_ready),

        .address_consume(write_address_consume),
        .data_consume(write_data_consume),
        .write_enable(write_enable),
        .response_generate(write_response_generate)

    );

    // Write response channel

    axi_b_channel b_channel (

        .clk(clk),
        .reset(reset),

        .response_generate(write_response_generate),
        .response_error(write_error),
        .response_ready(write_response_ready),

        .bresp(bresp),
        .bvalid(bvalid),
        .bready(bready)

    );

    // Read address channel

    axi_ar_channel ar_channel (

        .clk(clk),
        .reset(reset),

        .araddr(araddr),
        .arprot(arprot),
        .arvalid(arvalid),
        .arready(arready),

        .address_consume(read_address_consume),
        .stored_address(stored_read_address),
        .stored_protection(stored_read_protection),
        .address_pending(read_address_pending)

    );

    // Read controller

    axi_read_channel read_controller (

        .reset(reset),

        .address_pending(read_address_pending),
        .response_ready(read_response_ready),

        .address_consume(read_address_consume),
        .response_generate(read_response_generate)

    );

    // Read data channel

    axi_r_channel r_channel (

        .clk(clk),
        .reset(reset),

        .response_generate(read_response_generate),
        .response_error(read_error),
        .response_data(register_read_data),
        .response_ready(read_response_ready),

        .rdata(rdata),
        .rresp(rresp),
        .rvalid(rvalid),
        .rready(rready)

    );

    // Register bank

    axi_register_bank register_bank (

        .clk(clk),
        .reset(reset),

        .write_enable(write_enable),
        .write_address(stored_write_address),
        .write_data(stored_write_data),
        .write_strobe(stored_write_strobe),

        .read_address(stored_read_address),
        .read_data(register_read_data),

        .write_error(write_error),
        .read_error(read_error)

    );

endmodule