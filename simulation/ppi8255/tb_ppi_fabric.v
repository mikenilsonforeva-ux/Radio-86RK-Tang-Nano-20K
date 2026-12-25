`timescale 1ns/1ps

module tb_ppi_fabric;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;
    reg cyc = 0, stb = 0, we = 0;
    reg [1:0] addr = 0;
    reg [7:0] wdata = 0;
    reg keyboard_select = 0, external_select = 0;
    reg [7:0] ka_in = 8'hFF, kb_in = 8'hFE, kc_in = 8'hF0;
    reg [7:0] ea_in = 8'h12, eb_in = 8'h34, ec_in = 8'h56;
    wire [7:0] rdata;
    wire ack;
    wire [7:0] ka_out, kb_out, kc_out, ea_out, eb_out, ec_out;
    wire ka_oe, kb_oe, kcu_oe, kcl_oe;
    wire ea_oe, eb_oe, ecu_oe, ecl_oe;

    radio86rk_ppi_fabric dut (
        .clk(clk), .reset(reset), .cyc(cyc), .stb(stb), .we(we),
        .addr(addr), .wdata(wdata),
        .keyboard_select(keyboard_select), .external_select(external_select),
        .rdata(rdata), .ack(ack),
        .keyboard_port_a_in(ka_in), .keyboard_port_b_in(kb_in),
        .keyboard_port_c_in(kc_in),
        .keyboard_port_a_out(ka_out), .keyboard_port_b_out(kb_out),
        .keyboard_port_c_out(kc_out), .keyboard_port_a_oe(ka_oe),
        .keyboard_port_b_oe(kb_oe), .keyboard_port_c_upper_oe(kcu_oe),
        .keyboard_port_c_lower_oe(kcl_oe),
        .external_port_a_in(ea_in), .external_port_b_in(eb_in),
        .external_port_c_in(ec_in),
        .external_port_a_out(ea_out), .external_port_b_out(eb_out),
        .external_port_c_out(ec_out), .external_port_a_oe(ea_oe),
        .external_port_b_oe(eb_oe), .external_port_c_upper_oe(ecu_oe),
        .external_port_c_lower_oe(ecl_oe)
    );

    task access;
        input is_keyboard;
        input write_enable;
        input [1:0] register_address;
        input [7:0] write_value;
        output [7:0] read_value;
        integer cycles;
        begin
            @(negedge clk);
            keyboard_select = is_keyboard;
            external_select = !is_keyboard;
            cyc = 1; stb = 1; we = write_enable;
            addr = register_address; wdata = write_value;
            cycles = 0;
            while (!ack && cycles < 8) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (!ack) $fatal(1, "PPI fabric timeout");
            read_value = rdata;
            @(negedge clk);
            cyc = 0; stb = 0; we = 0;
            keyboard_select = 0; external_select = 0;
            @(negedge clk);
        end
    endtask

    reg [7:0] value;
    initial begin
        repeat (3) @(negedge clk);
        reset = 0;
        repeat (2) @(negedge clk);

        if (ka_oe || ea_oe) $fatal(1, "Both PPIs must reset with inputs");
        access(1, 1, 2'b11, 8'h8A, value);
        access(1, 1, 2'b00, 8'h7F, value);
        if (!ka_oe || ka_out !== 8'h7F)
            $fatal(1, "Keyboard PPI D20 scan output failed");
        if (ea_oe || eb_oe || ecu_oe || ecl_oe)
            $fatal(1, "Expansion PPI D14 must remain all-input after D20 writes");

        access(0, 0, 2'b00, 0, value);
        if (value !== 8'h12) $fatal(1, "D14 Port A read failed: %02h", value);
        access(1, 0, 2'b01, 0, value);
        if (value !== 8'hFE) $fatal(1, "D20 Port B read failed: %02h", value);

        access(0, 1, 2'b11, 8'h80, value);
        access(0, 1, 2'b01, 8'hA6, value);
        if (!eb_oe || eb_out !== 8'hA6)
            $fatal(1, "Expansion PPI D14 configuration failed");
        if (ka_out !== 8'h7F)
            $fatal(1, "D14 writes must not disturb D20 state");

        $display("PASS: dual PPI D20/D14 isolation, independent register state, keyboard scan and expansion I/O");
        $finish;
    end

    initial begin
        #20000;
        $fatal(1, "PPI fabric testbench watchdog timeout");
    end
endmodule
