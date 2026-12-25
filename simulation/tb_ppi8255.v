`timescale 1ns/1ps

module tb_ppi8255;
    reg clk = 0;
    always #5 clk = ~clk;

    reg reset = 1;
    reg cyc = 0, stb = 0, we = 0;
    reg [1:0] addr = 0;
    reg [7:0] wdata = 0;
    wire [7:0] rdata;
    wire ack;

    reg [7:0] port_a_i = 8'hA5;
    reg [7:0] port_b_i = 8'h3C;
    reg [7:0] port_c_i = 8'hF0;
    wire [7:0] port_a_o, port_b_o, port_c_o;
    wire [7:0] port_a_oe, port_b_oe, port_c_oe;
    wire [7:0] control_word;

    integer ack_count;

    radio86rk_ppi8255 dut (
        .clk(clk), .reset(reset),
        .cyc(cyc), .stb(stb), .we(we), .addr(addr), .wdata(wdata),
        .rdata(rdata), .ack(ack),
        .port_a_i(port_a_i), .port_b_i(port_b_i), .port_c_i(port_c_i),
        .port_a_o(port_a_o), .port_b_o(port_b_o), .port_c_o(port_c_o),
        .port_a_oe(port_a_oe), .port_b_oe(port_b_oe), .port_c_oe(port_c_oe),
        .control_word(control_word)
    );

    task fail;
        input [255:0] message;
        begin
            $display("FAIL: %0s at %0t", message, $time);
            $fatal(1);
        end
    endtask

    task bus_write;
        input [1:0] reg_addr;
        input [7:0] value;
        begin
            @(negedge clk);
            addr = reg_addr; wdata = value; we = 1; cyc = 1; stb = 1;
            ack_count = 0;
            while (!ack && ack_count < 8) begin
                @(posedge clk);
                if (ack) ack_count = ack_count + 1;
            end
            if (!ack) fail("write timeout");
            @(negedge clk);
            cyc = 0; stb = 0; we = 0;
            @(posedge clk);
            if (ack) fail("ACK did not return low");
        end
    endtask

    task bus_read;
        input [1:0] reg_addr;
        output [7:0] value;
        begin
            @(negedge clk);
            addr = reg_addr; we = 0; cyc = 1; stb = 1;
            ack_count = 0;
            while (!ack && ack_count < 8) begin
                @(posedge clk);
                if (ack) ack_count = ack_count + 1;
            end
            if (!ack) fail("read timeout");
            value = rdata;
            @(negedge clk);
            cyc = 0; stb = 0;
            @(posedge clk);
            if (ack) fail("ACK did not return low");
        end
    endtask

    reg [7:0] value;
    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk); reset = 0;
        @(posedge clk);

        if (control_word !== 8'h9B) fail("reset control word must be 9B");
        if (port_a_oe !== 8'h00 || port_b_oe !== 8'h00 || port_c_oe !== 8'h00)
            fail("all ports must reset to input");

        bus_read(2'b00, value);
        if (value !== 8'hA5) fail("port A input read mismatch");
        bus_read(2'b01, value);
        if (value !== 8'h3C) fail("port B input read mismatch");
        bus_read(2'b10, value);
        if (value !== 8'hF0) fail("port C input read mismatch");

        // Mode 0, all ports output.
        bus_write(2'b11, 8'h80);
        if (port_a_oe !== 8'hFF || port_b_oe !== 8'hFF || port_c_oe !== 8'hFF)
            fail("mode-set direction decode for all-output word");
        bus_write(2'b00, 8'h5A);
        bus_write(2'b01, 8'hC3);
        bus_write(2'b10, 8'h96);
        if (port_a_o !== 8'h5A || port_b_o !== 8'hC3 || port_c_o !== 8'h96)
            fail("output latch write mismatch");
        bus_read(2'b00, value);
        if (value !== 8'h5A) fail("port A output readback mismatch");

        // Mixed direction: PA/PB output, PC upper input, PC lower output.
        bus_write(2'b11, 8'h88);
        if (port_a_o !== 8'h00 || port_b_o !== 8'h00 || port_c_o !== 8'h00)
            fail("mode-set must clear output latches");
        if (port_a_oe !== 8'hFF || port_b_oe !== 8'hFF || port_c_oe !== 8'h0F)
            fail("mixed port C direction decode mismatch");
        bus_write(2'b10, 8'h05);
        bus_read(2'b10, value);
        if (value !== 8'hF5) fail("mixed-direction port C read mismatch");

        // BSR: set PC2, then reset PC2. Does not alter mode word.
        bus_write(2'b11, 8'h05);
        if (port_c_o[2] !== 1'b1) fail("BSR set PC2 failed");
        bus_write(2'b11, 8'h04);
        if (port_c_o[2] !== 1'b0) fail("BSR reset PC2 failed");
        if (control_word !== 8'h88) fail("BSR must not change mode control word");

        // One request held across multiple clocks must generate exactly one ACK.
        @(negedge clk); addr = 0; we = 0; cyc = 1; stb = 1;
        ack_count = 0;
        repeat (6) begin
            @(posedge clk);
            if (ack) ack_count = ack_count + 1;
        end
        if (ack_count != 1) fail("held request must generate exactly one ACK");
        @(negedge clk); cyc = 0; stb = 0;
        @(posedge clk);

        $display("PASS: PPI 8255 reset, mode-0 I/O, mixed port-C direction, BSR and ACK");
        $finish;
    end
endmodule
