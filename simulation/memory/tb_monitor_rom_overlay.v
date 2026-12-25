`timescale 1ns/1ps

module tb_monitor_rom_overlay;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;

    reg cpu_req = 0;
    reg cpu_we = 0;
    reg [15:0] cpu_addr = 0;
    reg [15:0] bus_addr = 0;
    reg bus_we = 0;

    wire ram_sel, dma_sel, vg_sel, ext_sel, key_sel, rom_sel;
    wire [10:0] rom_addr;
    wire overlay;

    wire [7:0] rom_rdata;
    wire rom_ack;

    radio86rk_address_decoder #(.RAM_ADDR_WIDTH(14)) decoder (
        .clk(clk), .reset(reset),
        .cpu_req(cpu_req), .cpu_addr(cpu_addr),
        .bus_addr(bus_addr), .bus_we(bus_we),
        .ram_select(ram_sel), .dma_register_select(dma_sel),
        .vg75_select(vg_sel), .ppi_external_select(ext_sel),
        .ppi_keyboard_select(key_sel), .monitor_rom_select(rom_sel),
        .monitor_rom_addr(rom_addr), .boot_overlay_active(overlay)
    );

    radio86rk_monitor_rom #(
        .INIT_FILE("simulation/memory/boot_test_rom.hex")
    ) monitor (
        .clk(clk), .reset(reset), .select(rom_sel),
        .cyc(cpu_req), .stb(cpu_req), .addr(rom_addr),
        .rdata(rom_rdata), .ack(rom_ack)
    );

    task read_rom(input [15:0] a, input [7:0] expected);
        begin
            @(negedge clk);
            cpu_req = 1; cpu_we = 0; cpu_addr = a;
            bus_addr = a; bus_we = 0;
            wait (rom_ack === 1'b1);
            if (rom_rdata !== expected) begin
                $display("FAIL: ROM read %04x expected %02x got %02x", a, expected, rom_rdata);
                $fatal(1);
            end
            @(negedge clk);
            cpu_req = 0;
            @(posedge clk); #1;
        end
    endtask

    initial begin
        #10000;
        $display("FAIL: monitor ROM overlay watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Synthetic test ROM: JMP F803h at offset 0; HLT at offset 3.
        read_rom(16'h0000, 8'hC3);
        read_rom(16'h0001, 8'h03);
        read_rom(16'h0002, 8'hF8);

        // First fetch at F803h releases the overlay and selects physical ROM.
        read_rom(16'hF803, 8'h3E);
        read_rom(16'hF808, 8'h3E);
        read_rom(16'hF80D, 8'h3A);
        read_rom(16'hF815, 8'h76);
        read_rom(16'hF819, 8'h3E);
        read_rom(16'hF81E, 8'h76);
        if (overlay) $fatal(1, "boot overlay remained active after high-address CPU read");

        // Normal monitor mapping starts at F800h, physical offset zero.
        read_rom(16'hF800, 8'hC3);

        $display("PASS: synthetic 2K monitor ROM, low reset overlay, jump to F803h, diagnostic bytes and normal ROM mapping");
        $finish;
    end
endmodule
