`timescale 1ns/1ps

module tb_address_decoder;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;

    reg cpu_req = 0;
    reg cpu_we = 0;
    reg [15:0] cpu_addr = 0;
    reg [15:0] bus_addr = 0;
    reg bus_we = 0;

    wire ram16, dma16, vg16, ext16, key16, rom16;
    wire [10:0] rom_addr16;
    wire overlay16;

    wire ram32, dma32, vg32, ext32, key32, rom32;
    wire [10:0] rom_addr32;
    wire overlay32;

    radio86rk_address_decoder #(.RAM_ADDR_WIDTH(14)) dec16 (
        .clk(clk), .reset(reset),
        .cpu_req(cpu_req), .cpu_addr(cpu_addr),
        .bus_addr(bus_addr), .bus_we(bus_we),
        .ram_select(ram16), .dma_register_select(dma16),
        .vg75_select(vg16), .ppi_external_select(ext16),
        .ppi_keyboard_select(key16), .monitor_rom_select(rom16),
        .monitor_rom_addr(rom_addr16), .boot_overlay_active(overlay16)
    );

    radio86rk_address_decoder #(.RAM_ADDR_WIDTH(15)) dec32 (
        .clk(clk), .reset(reset),
        .cpu_req(cpu_req), .cpu_addr(cpu_addr),
        .bus_addr(bus_addr), .bus_we(bus_we),
        .ram_select(ram32), .dma_register_select(dma32),
        .vg75_select(vg32), .ppi_external_select(ext32),
        .ppi_keyboard_select(key32), .monitor_rom_select(rom32),
        .monitor_rom_addr(rom_addr32), .boot_overlay_active(overlay32)
    );

    task check_peripheral(input [15:0] a, input bit wr,
                          input integer expected);
        begin
            bus_addr = a;
            bus_we = wr;
            #1;
            case (expected)
                1: if (!dma16 || dma32 !== 1'b1) $fatal(1, "DMA decode failed at %04x", a);
                2: if (!vg16 || !vg32) $fatal(1, "VG75 decode failed at %04x", a);
                3: if (!ext16 || !ext32) $fatal(1, "external PPI decode failed at %04x", a);
                4: if (!key16 || !key32) $fatal(1, "keyboard PPI decode failed at %04x", a);
            endcase
        end
    endtask

    initial begin
        #5000;
        $display("FAIL: address decoder watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Reset-time monitor ROM overlay: low 2 KiB maps to ROM.
        bus_addr = 16'h0000; bus_we = 0;
        #1;
        if (!overlay16 || !overlay32 || !rom16 || !rom32 || ram16 || ram32 ||
            rom_addr16 !== 11'h000) $fatal(1, "reset ROM overlay must override RAM at 0000h");

        bus_addr = 16'h0800; #1;
        if (!ram16 || !ram32 || rom16 || rom32)
            $fatal(1, "RAM must remain available above the 2 KiB boot overlay");

        bus_addr = 16'h0002;
        #1;
        if (!rom16 || rom_addr16 !== 11'h002) $fatal(1, "reset ROM offset decode failed");

        // A CPU read at F803h represents the monitor JMP destination.
        // Overlay is released on the active clock edge; the same held bus
        // request then selects the normal ROM window at offset 003h.
        cpu_req = 1; cpu_we = 0; cpu_addr = 16'hF803;
        bus_addr = 16'hF803; bus_we = 0;
        #1;
        if (rom16) $fatal(1, "normal ROM must not be selected before overlay release");
        @(posedge clk); #1;
        if (overlay16 || overlay32 || !rom16 || !rom32 ||
            rom_addr16 !== 11'h003) $fatal(1, "normal ROM mapping/release failed");
        cpu_req = 0;
        bus_addr = 16'h0000; bus_we = 0; #1;
        if (!ram16 || !ram32 || rom16 || rom32)
            $fatal(1, "low RAM must be restored after ROM overlay release");

        // ROM is read-only; D2 shares the high 8 KiB window for writes.
        bus_addr = 16'hE000; bus_we = 0; #1;
        if (rom16 || dma16) $fatal(1, "E000h read must not select ROM or DMA registers");
        bus_we = 1; #1;
        if (!dma16 || !dma32) $fatal(1, "DMA register window decode failed");
        bus_addr = 16'hF800; bus_we = 1; #1;
        if (!dma16 || rom16) $fatal(1, "high-window write decode failed");
        bus_we = 0; #1;
        if (!rom16 || dma16) $fatal(1, "monitor ROM read decode failed");

        check_peripheral(16'hC000, 0, 2);
        check_peripheral(16'hA000, 1, 3);
        check_peripheral(16'h8000, 1, 4);

        // 16 KiB and 32 KiB low-RAM boundaries.
        bus_addr = 16'h3FFF; #1;
        if (!ram16 || !ram32) $fatal(1, "RAM end 3FFFh should be valid in both configs");
        bus_addr = 16'h4000; #1;
        if (ram16 || !ram32) $fatal(1, "4000h should be outside 16K but inside 32K RAM");
        bus_addr = 16'h7FFF; #1;
        if (ram16 || !ram32) $fatal(1, "7FFFh should be valid only in 32K RAM");
        bus_addr = 16'h8000; #1;
        if (ram16 || ram32) $fatal(1, "8000h must be outside both RAM configurations");

        // Reset re-arms the overlay.
        reset = 1;
        @(posedge clk); #1;
        if (!overlay16 || !overlay32) $fatal(1, "reset did not re-arm ROM overlay");

        $display("PASS: peripheral windows, 16K/32K RAM decode, ROM window and reset overlay");
        $finish;
    end
endmodule
