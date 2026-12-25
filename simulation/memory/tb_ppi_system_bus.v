`timescale 1ns/1ps

module tb_ppi_system_bus;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;

    reg cpu_cyc = 0;
    reg cpu_stb = 0;
    reg cpu_we = 0;
    reg [15:0] cpu_addr = 0;
    reg [7:0] cpu_wdata = 0;
    wire [7:0] cpu_rdata;
    wire cpu_ack;

    wire [7:0] ppa_o, ppb_o, ppc_o;
    wire [7:0] ppa_oe, ppb_oe, ppc_oe;
    wire ppi_kbd_select, ram_select;
    wire dma_register_select, vg75_select, ppi_external_select;
    wire monitor_rom_select, bus_busy, bus_owner_dma;

    reg [7:0] read_value;

    reg keyboard_matrix_enable = 1'b0;
    reg [63:0] keyboard_matrix_keys = 64'h0;
    reg keyboard_key_ss = 1'b0;
    reg keyboard_key_us = 1'b0;
    reg keyboard_key_ruslat = 1'b0;
    reg keyboard_tape_input_active = 1'b0;
    wire keyboard_tape_output;
    wire keyboard_ruslat_led;

    radio86rk_system_bus #(.RAM_ADDR_WIDTH(14)) dut (
        .clk(clk), .reset(reset),
        .cpu_cyc(cpu_cyc), .cpu_stb(cpu_stb), .cpu_we(cpu_we),
        .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata),
        .cpu_rdata(cpu_rdata), .cpu_ack(cpu_ack),
        .dma_req(1'b0), .dma_we(1'b0), .dma_addr(16'h0000),
        .dma_wdata(8'h00), .dma_rdata(), .dma_ack(),
        .peripheral_rdata(8'hFF), .peripheral_ack(1'b0),
        .ppi_keyboard_port_a_i(8'hFF),
        .ppi_keyboard_port_b_i(8'h5A),
        .ppi_keyboard_port_c_i(8'hA6),
        .keyboard_matrix_enable_i(keyboard_matrix_enable),
        .keyboard_matrix_keys_i(keyboard_matrix_keys),
        .keyboard_key_ss_i(keyboard_key_ss),
        .keyboard_key_us_i(keyboard_key_us),
        .keyboard_key_ruslat_i(keyboard_key_ruslat),
        .keyboard_tape_input_active_i(keyboard_tape_input_active),
        .keyboard_tape_output_o(keyboard_tape_output),
        .keyboard_ruslat_led_drive_o(keyboard_ruslat_led),
        .ppi_keyboard_port_a_o(ppa_o),
        .ppi_keyboard_port_b_o(ppb_o),
        .ppi_keyboard_port_c_o(ppc_o),
        .ppi_keyboard_port_a_oe(ppa_oe),
        .ppi_keyboard_port_b_oe(ppb_oe),
        .ppi_keyboard_port_c_oe(ppc_oe),
        .dma_register_select(dma_register_select),
        .vg75_select(vg75_select),
        .ppi_external_select(ppi_external_select),
        .ppi_keyboard_select(ppi_kbd_select),
        .monitor_rom_select(monitor_rom_select),
        .ram_select(ram_select),
        .bus_busy(bus_busy), .bus_owner_dma(bus_owner_dma)
    );

    task access;
        input write_enable;
        input [15:0] address;
        input [7:0] write_value;
        output [7:0] result;
        begin
            @(negedge clk);
            cpu_cyc = 1'b1;
            cpu_stb = 1'b1;
            cpu_we = write_enable;
            cpu_addr = address;
            cpu_wdata = write_value;
            wait (cpu_ack === 1'b1);
            result = cpu_rdata;
            @(negedge clk);
            cpu_cyc = 1'b0;
            cpu_stb = 1'b0;
            repeat (3) @(posedge clk);
        end
    endtask

    initial begin
        #200000;
        $display("FAIL: PPI system-bus integration watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (5) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        access(1'b0, 16'h8003, 8'h00, read_value);
        if (read_value !== 8'h9B) begin
            $display("FAIL: D20 reset control word expected 9Bh, got %02x", read_value);
            $fatal(1);
        end

        access(1'b1, 16'h8003, 8'h80, read_value);
        access(1'b1, 16'h8000, 8'hA5, read_value);
        if (ppa_o !== 8'hA5 || ppa_oe !== 8'hFF) begin
            $display("FAIL: PA output latch/enable mismatch: data=%02x oe=%02x", ppa_o, ppa_oe);
            $fatal(1);
        end

        access(1'b0, 16'h8000, 8'h00, read_value);
        if (read_value !== 8'hA5) begin
            $display("FAIL: D20 PA readback expected A5h, got %02x", read_value);
            $fatal(1);
        end

        access(1'b1, 16'h8003, 8'h82, read_value);
        access(1'b0, 16'h8001, 8'h00, read_value);
        if (read_value !== 8'h5A) begin
            $display("FAIL: D20 PB input expected 5Ah, got %02x", read_value);
            $fatal(1);
        end

        access(1'b1, 16'h8003, 8'h80, read_value);
        access(1'b1, 16'h8003, 8'h01, read_value); // BSR: set PC0.
        access(1'b0, 16'h8002, 8'h00, read_value);
        if (read_value[0] !== 1'b1) begin
            $display("FAIL: D20 BSR did not set PC0, PC=%02x", read_value);
            $fatal(1);
        end

        // Enable the physical keyboard model and program the monitor's
        // standard D20 mode: PA out, PB in, PC upper in, PC lower out.
        keyboard_matrix_enable = 1'b1;
        access(1'b1, 16'h8003, 8'h8A, read_value);
        access(1'b1, 16'h8000, 8'hFB, read_value); // Select PA2 (active low).
        keyboard_matrix_keys[3*8+2] = 1'b1;       // PB3 <-> PA2 contact.
        access(1'b0, 16'h8001, 8'h00, read_value);
        if (read_value !== 8'hF7) begin
            $display("FAIL: physical D20 matrix scan expected F7h, got %02x", read_value);
            $fatal(1);
        end

        keyboard_matrix_keys = 64'h0;
        access(1'b0, 16'h8001, 8'h00, read_value);
        if (read_value !== 8'hFF) begin
            $display("FAIL: released keyboard matrix should read FFh, got %02x", read_value);
            $fatal(1);
        end

        keyboard_key_us = 1'b1;
        access(1'b0, 16'h8002, 8'h00, read_value);
        if (read_value[7:4] !== 4'hB) begin
            $display("FAIL: US modifier must pull PC6 low, PC=%02x", read_value);
            $fatal(1);
        end
        keyboard_key_us = 1'b0;

        keyboard_key_ss = 1'b1;
        access(1'b0, 16'h8002, 8'h00, read_value);
        if (read_value[7:4] !== 4'hD) begin
            $display("FAIL: SS modifier must pull PC5 low, PC=%02x", read_value);
            $fatal(1);
        end
        keyboard_key_ss = 1'b0;

        keyboard_key_ruslat = 1'b1;
        access(1'b0, 16'h8002, 8'h00, read_value);
        if (read_value[7:4] !== 4'h7) begin
            $display("FAIL: RUS/LAT modifier must pull PC7 low, PC=%02x", read_value);
            $fatal(1);
        end
        keyboard_key_ruslat = 1'b0;

        keyboard_tape_input_active = 1'b1;
        access(1'b0, 16'h8002, 8'h00, read_value);
        if (read_value[7:4] !== 4'hD) begin
            $display("FAIL: cassette input must share active-low PC5, PC=%02x", read_value);
            $fatal(1);
        end
        keyboard_tape_input_active = 1'b0;

        access(1'b1, 16'h8003, 8'h01, read_value); // BSR set PC0.
        access(1'b1, 16'h8003, 8'h07, read_value); // BSR set PC3.
        if (keyboard_tape_output !== 1'b1 || keyboard_ruslat_led !== 1'b1) begin
            $display("FAIL: PC0 tape output / PC3 LED control mismatch");
            $fatal(1);
        end

        $display("PASS: D20 bus registers, physical 8x8 matrix scan, active-low modifiers, tape input/output, LED control and ACK");
        $finish;
    end
endmodule
