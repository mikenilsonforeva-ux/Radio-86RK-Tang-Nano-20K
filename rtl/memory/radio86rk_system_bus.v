`timescale 1ns/1ps

// First integrated Radio-86RK system bus.
// CPU/DMA arbitration feeds the original address decoder, low RAM and
// monitor ROM. Peripheral select outputs are exposed for later PPI/VG75/DMA
// register models; peripheral_ack/data are supplied by those future models.
module radio86rk_system_bus #(
    parameter integer RAM_ADDR_WIDTH = 14,
    parameter ROM_INIT_FILE = ""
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

    input  wire [7:0]  peripheral_rdata,
    input  wire        peripheral_ack,

    // Keyboard/tape PPI D20 external pins.
    input  wire [7:0]  ppi_keyboard_port_a_i,
    input  wire [7:0]  ppi_keyboard_port_b_i,
    input  wire [7:0]  ppi_keyboard_port_c_i,
    output wire [7:0]  ppi_keyboard_port_a_o,
    output wire [7:0]  ppi_keyboard_port_b_o,
    output wire [7:0]  ppi_keyboard_port_c_o,
    output wire [7:0]  ppi_keyboard_port_a_oe,
    output wire [7:0]  ppi_keyboard_port_b_oe,
    output wire [7:0]  ppi_keyboard_port_c_oe,

    output wire        dma_register_select,
    output wire        vg75_select,
    output wire        ppi_external_select,
    output wire        ppi_keyboard_select,
    output wire        monitor_rom_select,
    output wire        ram_select,

    output wire        bus_busy,
    output wire        bus_owner_dma
);

    wire        slave_cyc;
    wire        slave_stb;
    wire        slave_we;
    wire [15:0] slave_addr;
    wire [7:0]  slave_wdata;
    wire [7:0]  slave_rdata;
    wire        slave_ack;

    wire [10:0] monitor_rom_addr;
    wire [7:0] ram_rdata;
    wire       ram_ack;
    wire [7:0] rom_rdata;
    wire       rom_ack;
    wire [7:0] keyboard_ppi_rdata;
    wire       keyboard_ppi_ack;
    wire       peripheral_select;

    radio86rk_bus_arbiter arbiter (
        .clk(clk), .reset(reset),
        .cpu_cyc(cpu_cyc), .cpu_stb(cpu_stb), .cpu_we(cpu_we),
        .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata),
        .cpu_rdata(cpu_rdata), .cpu_ack(cpu_ack),
        .dma_req(dma_req), .dma_we(dma_we),
        .dma_addr(dma_addr), .dma_wdata(dma_wdata),
        .dma_rdata(dma_rdata), .dma_ack(dma_ack),
        .slave_cyc(slave_cyc), .slave_stb(slave_stb),
        .slave_we(slave_we), .slave_addr(slave_addr),
        .slave_wdata(slave_wdata), .slave_rdata(slave_rdata),
        .slave_ack(slave_ack), .busy(bus_busy), .owner_dma(bus_owner_dma)
    );

    radio86rk_address_decoder #(.RAM_ADDR_WIDTH(RAM_ADDR_WIDTH)) decoder (
        .clk(clk), .reset(reset),
        .cpu_req(cpu_cyc && cpu_stb), .cpu_addr(cpu_addr),
        .bus_addr(slave_addr), .bus_we(slave_we),
        .ram_select(ram_select),
        .dma_register_select(dma_register_select),
        .vg75_select(vg75_select),
        .ppi_external_select(ppi_external_select),
        .ppi_keyboard_select(ppi_keyboard_select),
        .monitor_rom_select(monitor_rom_select),
        .monitor_rom_addr(monitor_rom_addr),
        .boot_overlay_active()
    );

    radio86rk_bram #(.ADDR_WIDTH(RAM_ADDR_WIDTH)) ram (
        .clk(clk), .reset(reset), .select(ram_select),
        .cyc(slave_cyc), .stb(slave_stb), .we(slave_we),
        .addr(slave_addr), .wdata(slave_wdata),
        .rdata(ram_rdata), .ack(ram_ack)
    );

    radio86rk_monitor_rom #(.INIT_FILE(ROM_INIT_FILE)) monitor_rom (
        .clk(clk), .reset(reset), .select(monitor_rom_select),
        .cyc(slave_cyc), .stb(slave_stb), .addr(monitor_rom_addr),
        .rdata(rom_rdata), .ack(rom_ack)
    );

    // D20 is now a real bus slave at 8000h-9FFFh. A1:A0 select
    // PA/PB/PC/control; the 8 KiB decode window aliases those four registers.
    radio86rk_ppi8255 keyboard_ppi (
        .clk(clk), .reset(reset),
        .cyc(slave_cyc && ppi_keyboard_select),
        .stb(slave_stb && ppi_keyboard_select),
        .we(slave_we), .addr(slave_addr[1:0]), .wdata(slave_wdata),
        .rdata(keyboard_ppi_rdata), .ack(keyboard_ppi_ack),
        .port_a_i(ppi_keyboard_port_a_i),
        .port_b_i(ppi_keyboard_port_b_i),
        .port_c_i(ppi_keyboard_port_c_i),
        .port_a_o(ppi_keyboard_port_a_o),
        .port_b_o(ppi_keyboard_port_b_o),
        .port_c_o(ppi_keyboard_port_c_o),
        .port_a_oe(ppi_keyboard_port_a_oe),
        .port_b_oe(ppi_keyboard_port_b_oe),
        .port_c_oe(ppi_keyboard_port_c_oe),
        .control_word()
    );

    assign peripheral_select = dma_register_select | vg75_select |
                               ppi_external_select;

    assign slave_rdata = monitor_rom_select ? rom_rdata :
                         ram_select ? ram_rdata :
                         ppi_keyboard_select ? keyboard_ppi_rdata :
                         peripheral_rdata;

    assign slave_ack = rom_ack | ram_ack |
                       (ppi_keyboard_select && keyboard_ppi_ack) |
                       (peripheral_select && peripheral_ack);

endmodule
