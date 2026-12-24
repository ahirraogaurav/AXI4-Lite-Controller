`timescale 1ns/1ps

module axi_top (

    input wire clk,
    input wire reset,

    // Application write interface
    input wire write_start,
    input wire [31:0] write_address,
    input wire [31:0] write_data,
    input wire [3:0] write_strobe,

    output wire write_busy,
    output wire write_done,
    output wire [1:0] write_response,

    // Application read interface
    input wire read_start,
    input wire [31:0] read_address,

    output wire read_busy,
    output wire read_done,
    output wire [31:0] read_data,
    output wire [1:0] read_response

);

    // AXI write address channel

    wire [31:0] awaddr;
    wire [2:0] awprot;
    wire awvalid;
    wire awready;

    // AXI write data channel

    wire [31:0] wdata;
    wire [3:0] wstrb;
    wire wvalid;
    wire wready;

    // AXI write response channel

    wire [1:0] bresp;
    wire bvalid;
    wire bready;

    // AXI read address channel

    wire [31:0] araddr;
    wire [2:0] arprot;
    wire arvalid;
    wire arready;

    // AXI read data channel

    wire [31:0] rdata;
    wire [1:0] rresp;
    wire rvalid;
    wire rready;

    // =====================================
    // AXI MASTER
    // =====================================

    axi_master master (

        .clk(clk),
        .reset(reset),

        .write_start(write_start),
        .write_address(write_address),
        .write_data(write_data),
        .write_strobe(write_strobe),

        .write_busy(write_busy),
        .write_done(write_done),
        .write_response(write_response),

        .read_start(read_start),
        .read_address(read_address),

        .read_busy(read_busy),
        .read_done(read_done),
        .read_data(read_data),
        .read_response(read_response),

        .awaddr(awaddr),
        .awprot(awprot),
        .awvalid(awvalid),
        .awready(awready),

        .wdata(wdata),
        .wstrb(wstrb),
        .wvalid(wvalid),
        .wready(wready),

        .bresp(bresp),
        .bvalid(bvalid),
        .bready(bready),

        .araddr(araddr),
        .arprot(arprot),
        .arvalid(arvalid),
        .arready(arready),

        .rdata(rdata),
        .rresp(rresp),
        .rvalid(rvalid),
        .rready(rready)

    );

    // =====================================
    // AXI SLAVE
    // =====================================

    axi_slave slave (

        .clk(clk),
        .reset(reset),

        .awaddr(awaddr),
        .awprot(awprot),
        .awvalid(awvalid),
        .awready(awready),

        .wdata(wdata),
        .wstrb(wstrb),
        .wvalid(wvalid),
        .wready(wready),

        .bresp(bresp),
        .bvalid(bvalid),
        .bready(bready),

        .araddr(araddr),
        .arprot(arprot),
        .arvalid(arvalid),
        .arready(arready),

        .rdata(rdata),
        .rresp(rresp),
        .rvalid(rvalid),
        .rready(rready)

    );

endmodule