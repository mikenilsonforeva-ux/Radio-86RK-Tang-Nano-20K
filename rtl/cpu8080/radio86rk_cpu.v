// Radio-86RK CPU wrapper around the CC-BY-3.0 vm80_wb core.
// The wrapper exposes a unified 16-bit memory bus. Peripheral registers
// are expected to be decoded in the same address space as RAM/ROM.
`timescale 1ns/1ps
module radio86rk_cpu (
    input  wire        clk,
    input  wire        reset,
    input  wire        cpu_enable,
    input  wire        irq,

    output wire [15:0] bus_addr,
    output wire [7:0]  bus_wdata,
    input  wire [7:0]  bus_rdata,
    output wire        bus_req,
    output wire        bus_we,
    input  wire        bus_ack,

    output wire [5:0]  cycle_tags,
    output wire        interrupt_enable
);

    wire [15:0] wb_adr;
    wire [7:0]  wb_dat_o;
    wire [7:0]  wb_dat_i;
    wire        wb_cyc;
    wire        wb_we;
    wire        wb_stb;
    wire        wb_ack;

    wire [5:0] cycle_tags_internal;
    wire vm_inte;

    assign bus_addr  = wb_adr;
    assign bus_wdata = wb_dat_o;
    assign bus_req   = wb_cyc & wb_stb;
    assign bus_we    = wb_we;
    assign cycle_tags = cycle_tags_internal;
    assign interrupt_enable = vm_inte;

    assign wb_dat_i = bus_rdata;
    assign wb_ack   = bus_ack & bus_req;

    vm80_wb cpu_i (
        .wb_clk_i (clk),
        .wb_rst_i (reset),
        .wb_adr_o (wb_adr),
        .wb_dat_o (wb_dat_o),
        .wb_dat_i (wb_dat_i),
        .wb_cyc_o (wb_cyc),
        .wb_we_o  (wb_we),
        .wb_stb_o (wb_stb),
        .wb_ack_i (wb_ack),
        .wb_tgc_o (cycle_tags_internal),
        .vm_cena  (cpu_enable),
        .vm_irq   (irq),
        .vm_inte  (vm_inte)
    );

endmodule
