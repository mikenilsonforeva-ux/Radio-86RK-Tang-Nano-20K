`timescale 1ns/1ps

module tb_system_boot;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;
    reg cpu_enable = 1;
    reg irq = 0;

    wire [15:0] cpu_addr;
    wire [7:0] cpu_wdata;
    wire [7:0] cpu_rdata;
    wire cpu_req;
    wire cpu_we;
    wire cpu_ack;
    wire [5:0] cycle_tags;
    wire interrupt_enable;

    reg dma_req = 0;
    reg dma_we = 0;
    reg [15:0] dma_addr = 0;
    reg [7:0] dma_wdata = 0;
    wire [7:0] dma_rdata;
    wire dma_ack;

    wire dma_register_select, vg75_select, ppi_external_select;
    wire ppi_keyboard_select, monitor_rom_select, ram_select;
    wire bus_busy, bus_owner_dma;

    integer cycles;

    radio86rk_cpu cpu (
        .clk(clk), .reset(reset), .cpu_enable(cpu_enable), .irq(irq),
        .bus_addr(cpu_addr), .bus_wdata(cpu_wdata), .bus_rdata(cpu_rdata),
        .bus_req(cpu_req), .bus_we(cpu_we), .bus_ack(cpu_ack),
        .cycle_tags(cycle_tags), .interrupt_enable(interrupt_enable)
    );

    radio86rk_system_bus #(
        .RAM_ADDR_WIDTH(14),
        .ROM_INIT_FILE("simulation/memory/boot_test_rom.hex")
    ) system_bus (
        .clk(clk), .reset(reset),
        .cpu_cyc(cpu_req), .cpu_stb(cpu_req), .cpu_we(cpu_we),
        .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata),
        .cpu_rdata(cpu_rdata), .cpu_ack(cpu_ack),
        .dma_req(dma_req), .dma_we(dma_we), .dma_addr(dma_addr),
        .dma_wdata(dma_wdata), .dma_rdata(dma_rdata), .dma_ack(dma_ack),
        .peripheral_rdata(8'hFF), .peripheral_ack(1'b0),
        .ppi_keyboard_port_a_i(8'hFF),
        .ppi_keyboard_port_b_i(8'hFF),
        .ppi_keyboard_port_c_i(8'hFF),
        .keyboard_matrix_enable_i(1'b0),
        .keyboard_matrix_keys_i(64'h0),
        .keyboard_key_ss_i(1'b0), .keyboard_key_us_i(1'b0),
        .keyboard_key_ruslat_i(1'b0),
        .keyboard_tape_input_active_i(1'b0),
        .keyboard_tape_output_o(), .keyboard_ruslat_led_drive_o(),
        .ppi_keyboard_port_a_o(), .ppi_keyboard_port_b_o(),
        .ppi_keyboard_port_c_o(), .ppi_keyboard_port_a_oe(),
        .ppi_keyboard_port_b_oe(), .ppi_keyboard_port_c_oe(),
        .dma_register_select(dma_register_select),
        .vg75_select(vg75_select),
        .ppi_external_select(ppi_external_select),
        .ppi_keyboard_select(ppi_keyboard_select),
        .monitor_rom_select(monitor_rom_select),
        .ram_select(ram_select),
        .bus_busy(bus_busy), .bus_owner_dma(bus_owner_dma)
    );

    initial begin
        #100000;
        $display("FAIL: integrated system boot watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (8) @(posedge clk);
        @(negedge clk);
        reset = 0;

        cycles = 0;
        while (cycles < 2000 && cycle_tags[5] !== 1'b1) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        if (cycle_tags[5] !== 1'b1) begin
            $display("FAIL: CPU did not reach HLT after reset-vector JMP");
            $fatal(1);
        end

        // The synthetic ROM program writes 5Ah to 1234h, reads it back,
        // compares it, and only writes EEh to 1235h if the read failed.
        // Read both locations through the DMA master to verify the real
        // CPU -> decoder -> RAM path independently of hierarchical probes.
        @(negedge clk);
        dma_req = 1; dma_we = 0; dma_addr = 16'h1234;
        wait (dma_ack === 1'b1);
        if (dma_rdata !== 8'h5A) begin
            $display("FAIL: expected RAM[1234h]=5Ah, got %02x", dma_rdata);
            $fatal(1);
        end
        @(negedge clk);
        dma_req = 0;

        @(negedge clk);
        dma_req = 1; dma_we = 0; dma_addr = 16'h1235;
        wait (dma_ack === 1'b1);
        if (dma_rdata !== 8'h00) begin
            $display("FAIL: failure marker RAM[1235h] should be 00h, got %02x", dma_rdata);
            $fatal(1);
        end
        @(negedge clk);
        dma_req = 0;

        $display("PASS: CPU reset boot overlay, JMP F803h, ROM execution, RAM write/read/compare and DMA readback in %0d CPU cycles", cycles);
        $finish;
    end
endmodule
