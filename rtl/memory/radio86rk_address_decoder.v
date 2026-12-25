`timescale 1ns/1ps

// Address decode for the original Radio-86RK memory map.
// The 8 KiB peripheral windows are selected by A15:A13.
// The 2 KiB monitor ROM is physically mapped at F800h-FFFFh and
// temporarily overlaid at 0000h-07FFh during reset startup.
module radio86rk_address_decoder #(
    parameter integer RAM_ADDR_WIDTH = 14
) (
    input  wire        clk,
    input  wire        reset,

    // CPU-side request is used only to release the reset-time ROM overlay.
    input  wire        cpu_req,
    input  wire [15:0] cpu_addr,

    // Address and direction of the currently selected shared-bus master.
    input  wire [15:0] bus_addr,
    input  wire        bus_we,

    output wire        ram_select,
    output wire        dma_register_select,
    output wire        vg75_select,
    output wire        ppi_external_select,
    output wire        ppi_keyboard_select,
    output wire        monitor_rom_select,
    output wire [10:0] monitor_rom_addr,
    output reg         boot_overlay_active
);

    wire [2:0] bus_block;
    wire low_boot_window;
    wire normal_rom_window;
    wire ram_address_valid;

    assign bus_block = bus_addr[15:13];
    assign low_boot_window = (bus_addr[15:11] == 5'b00000);
    assign normal_rom_window = (bus_addr[15:11] == 5'b11111);
    assign ram_address_valid = (bus_addr[15:RAM_ADDR_WIDTH] == {(16-RAM_ADDR_WIDTH){1'b0}});

    assign ram_select = ram_address_valid && !(boot_overlay_active && low_boot_window);

    // D2 and D17 share the top 8 KiB decode block:
    // D2 is write-selected, while D17 is read-selected.
    assign dma_register_select = (bus_block == 3'b111) && bus_we;
    assign monitor_rom_select =
        !bus_we &&
        ((boot_overlay_active && low_boot_window) ||
         (!boot_overlay_active && normal_rom_window));

    assign vg75_select = (bus_block == 3'b110);
    assign ppi_external_select = (bus_block == 3'b101);
    assign ppi_keyboard_select = (bus_block == 3'b100);

    assign monitor_rom_addr = bus_addr[10:0];

    // The original startup circuit releases the overlay when A15 becomes
    // high during a valid CPU bus cycle after the initial JMP from address 0000h.
    always @(posedge clk or posedge reset) begin
        if (reset)
            boot_overlay_active <= 1'b1;
        else if (boot_overlay_active && cpu_req && cpu_addr[15])
            boot_overlay_active <= 1'b0;
    end

endmodule
