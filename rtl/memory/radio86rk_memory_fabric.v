`timescale 1ns/1ps

// Initial low-memory fabric: CPU and DMA share the parameterized BRAM.
// Peripheral/ROM decoding and the RESET boot overlay are intentionally
// outside this block and will be added after the original decode is verified.
module radio86rk_memory_fabric #(
    parameter integer RAM_ADDR_WIDTH = 14
) (
    input  wire        clk,
    input  wire        reset,

    input  wire        cpu_cyc,
    input  wire        cpu_stb,
    input  wire        cpu_we,
    input  wire [15:0] cpu_addr,
    input  wire [7:0]  cpu_wdata,
    output wire [7:0]  cpu_rdata,
    output wire        cpu_ack,

    input  wire        dma_req,
    input  wire        dma_we,
    input  wire [15:0] dma_addr,
    input  wire [7:0]  dma_wdata,
    output wire [7:0]  dma_rdata,
    output wire        dma_ack,

    output wire        busy,
    output wire        owner_dma
);

    wire        mem_cyc;
    wire        mem_stb;
    wire        mem_we;
    wire [15:0] mem_addr;
    wire [7:0]  mem_wdata;
    wire [7:0]  mem_rdata;
    wire        mem_ack;

    radio86rk_bus_arbiter arbiter (
        .clk(clk),
        .reset(reset),
        .cpu_cyc(cpu_cyc),
        .cpu_stb(cpu_stb),
        .cpu_we(cpu_we),
        .cpu_addr(cpu_addr),
        .cpu_wdata(cpu_wdata),
        .cpu_rdata(cpu_rdata),
        .cpu_ack(cpu_ack),
        .dma_req(dma_req),
        .dma_we(dma_we),
        .dma_addr(dma_addr),
        .dma_wdata(dma_wdata),
        .dma_rdata(dma_rdata),
        .dma_ack(dma_ack),
        .slave_cyc(mem_cyc),
        .slave_stb(mem_stb),
        .slave_we(mem_we),
        .slave_addr(mem_addr),
        .slave_wdata(mem_wdata),
        .slave_rdata(mem_rdata),
        .slave_ack(mem_ack),
        .busy(busy),
        .owner_dma(owner_dma)
    );

    radio86rk_bram #(.ADDR_WIDTH(RAM_ADDR_WIDTH)) ram (
        .clk(clk),
        .reset(reset),
        .select(1'b1),
        .cyc(mem_cyc),
        .stb(mem_stb),
        .we(mem_we),
        .addr(mem_addr),
        .wdata(mem_wdata),
        .rdata(mem_rdata),
        .ack(mem_ack)
    );

endmodule
