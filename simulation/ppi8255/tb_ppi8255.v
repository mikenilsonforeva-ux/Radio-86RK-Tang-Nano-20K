`timescale 1ns/1ps

module tb_ppi8255;
    reg clk = 0;
    always #5 clk = ~clk;

    reg reset = 1;
    reg select = 0, cyc = 0, stb = 0, we = 0;
    reg [1:0] addr = 0;
    reg [7:0] wdata = 0;
    wire [7:0] rdata;
    wire ack;
    reg [7:0] pa_in = 8'hA5, pb_in = 8'hFE, pc_in = 8'hF0;
    wire [7:0] pa_out, pb_out, pc_out, control_word;
    wire pa_oe, pb_oe;
    wire [1:0] pc_upper_oe, pc_lower_oe;

    radio86rk_ppi8255 dut (
        .clk(clk), .reset(reset),
        .select(select), .cyc(cyc), .stb(stb), .we(we),
        .addr(addr), .wdata(wdata), .rdata(rdata), .ack(ack),
        .port_a_in(pa_in), .port_b_in(pb_in), .port_c_in(pc_in),
        .port_a_out(pa_out), .port_b_out(pb_out), .port_c_out(pc_out),
        .port_a_oe(pa_oe), .port_b_oe(pb_oe),
        .port_c_upper_oe(pc_upper_oe), .port_c_lower_oe(pc_lower_oe),
        .control_word(control_word)
    );

    task access;
        input write_enable;
        input [1:0] register_address;
        input [7:0] write_value;
        output [7:0] read_value;
        integer cycles;
        begin
            @(negedge clk);
            select = 1; cyc = 1; stb = 1;
            we = write_enable; addr = register_address; wdata = write_value;
            cycles = 0;
            while (!ack && cycles < 8) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (!ack) $fatal(1, "PPI bus timeout at register %0d", register_address);
            read_value = rdata;
            @(negedge clk);
            select = 0; cyc = 0; stb = 0; we = 0;
            @(negedge clk);
        end
    endtask

    reg [7:0] value;
    integer i;
    initial begin
        repeat (3) @(negedge clk);
        reset = 0;
        repeat (2) @(negedge clk);

        if (control_word !== 8'h9B) $fatal(1, "Reset control word must be 9B, got %02h", control_word);
        if (pa_oe || pb_oe || pc_upper_oe != 0 || pc_lower_oe != 0)
            $fatal(1, "All ports must be inputs after reset");

        // Radio-86RK keyboard PPI mode-0 direction layout: PA output,
        // PB input, PC[7:4] input and PC[3:0] output.
        access(1, 2'b11, 8'h8A, value);
        if (control_word !== 8'h8A || !pa_oe || pb_oe ||
            pc_upper_oe != 0 || pc_lower_oe != 2'b11)
            $fatal(1, "Mode-0 direction decode failed for control word 8A");

        access(1, 2'b00, 8'h7F, value);
        if (pa_out !== 8'h7F) $fatal(1, "Port A output latch failed");
        access(0, 2'b00, 0, value);
        if (value !== 8'h7F) $fatal(1, "Port A output readback failed");

        access(0, 2'b01, 0, value);
        if (value !== 8'hFE) $fatal(1, "Port B input read failed: %02h", value);

        access(1, 2'b10, 8'h05, value);
        if (pc_out[3:0] !== 4'h5) $fatal(1, "Port C output latch failed");
        access(0, 2'b10, 0, value);
        if (value !== 8'hF5) $fatal(1, "Mixed Port C read failed: %02h", value);

        // BSR: set PC2, then reset PC0. Direction configuration is preserved.
        access(1, 2'b11, 8'h05, value);
        if (pc_out[3:0] !== 4'h5) $fatal(1, "BSR set PC2 failed");
        access(1, 2'b11, 8'h00, value);
        if (pc_out[3:0] !== 4'h4) $fatal(1, "BSR reset PC0 failed");
        if (control_word !== 8'h8A) $fatal(1, "BSR must not alter mode control word");

        // Mode-set command to all-input configuration clears output latches.
        access(1, 2'b11, 8'h9B, value);
        if (pa_oe || pb_oe || pc_upper_oe != 0 || pc_lower_oe != 0)
            $fatal(1, "All-input mode direction decode failed");
        if (pa_out !== 0 || pb_out !== 0 || pc_out !== 0)
            $fatal(1, "Mode-set command must clear output latches");
        access(0, 2'b00, 0, value);
        if (value !== 8'hA5) $fatal(1, "Port A input read failed: %02h", value);
        access(0, 2'b01, 0, value);
        if (value !== 8'hFE) $fatal(1, "Port B input read after mode set failed");

        // Held request must be acknowledged only once.
        @(negedge clk);
        select = 1; cyc = 1; stb = 1; we = 0; addr = 2'b00;
        for (i = 0; i < 10; i = i + 1) begin
            @(negedge clk);
            if (i == 1 && !ack) $fatal(1, "Expected one ACK pulse for held request");
            if (i > 1 && ack) $fatal(1, "Duplicate ACK while request remained asserted");
        end
        select = 0; cyc = 0; stb = 0;
        repeat (3) @(negedge clk);

        $display("PASS: 8255 mode-0 direction control, PA/PB/PC read-write, mixed Port C, BSR, reset and single-ACK handshake");
        $finish;
    end

    initial begin
        #20000;
        $fatal(1, "PPI testbench watchdog timeout");
    end
endmodule
