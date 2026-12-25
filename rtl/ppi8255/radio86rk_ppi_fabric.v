`timescale 1ns/1ps

// Two-chip Radio-86RK PPI register fabric.
// Address-window selects are supplied by radio86rk_address_decoder:
// D20 keyboard PPI at 8000h and D14 expansion PPI at A000h.
// The low two address bits select PA/PB/PC/control in each chip.
module radio86rk_ppi_fabric (
    input  wire       clk,
    input  wire       reset,
    input  wire       cyc,
    input  wire       stb,
    input  wire       we,
    input  wire [1:0] addr,
    input  wire [7:0] wdata,
    input  wire       keyboard_select,
    input  wire       external_select,
    output wire [7:0] rdata,
    output wire       ack,

    input  wire [7:0] keyboard_port_a_in,
    input  wire [7:0] keyboard_port_b_in,
    input  wire [7:0] keyboard_port_c_in,
    output wire [7:0] keyboard_port_a_out,
    output wire [7:0] keyboard_port_b_out,
    output wire [7:0] keyboard_port_c_out,
    output wire       keyboard_port_a_oe,
    output wire       keyboard_port_b_oe,
    output wire       keyboard_port_c_upper_oe,
    output wire       keyboard_port_c_lower_oe,

    input  wire [7:0] external_port_a_in,
    input  wire [7:0] external_port_b_in,
    input  wire [7:0] external_port_c_in,
    output wire [7:0] external_port_a_out,
    output wire [7:0] external_port_b_out,
    output wire [7:0] external_port_c_out,
    output wire       external_port_a_oe,
    output wire       external_port_b_oe,
    output wire       external_port_c_upper_oe,
    output wire       external_port_c_lower_oe
);

    wire [7:0] keyboard_rdata;
    wire [7:0] external_rdata;
    wire keyboard_ack;
    wire external_ack;
    wire [7:0] unused_keyboard_control;
    wire [7:0] unused_external_control;

    radio86rk_ppi8255 keyboard_ppi (
        .clk(clk), .reset(reset),
        .select(keyboard_select), .cyc(cyc), .stb(stb), .we(we),
        .addr(addr), .wdata(wdata), .rdata(keyboard_rdata), .ack(keyboard_ack),
        .port_a_in(keyboard_port_a_in), .port_b_in(keyboard_port_b_in),
        .port_c_in(keyboard_port_c_in),
        .port_a_out(keyboard_port_a_out), .port_b_out(keyboard_port_b_out),
        .port_c_out(keyboard_port_c_out),
        .port_a_oe(keyboard_port_a_oe), .port_b_oe(keyboard_port_b_oe),
        .port_c_upper_oe(keyboard_port_c_upper_oe),
        .port_c_lower_oe(keyboard_port_c_lower_oe),
        .control_word(unused_keyboard_control)
    );

    radio86rk_ppi8255 external_ppi (
        .clk(clk), .reset(reset),
        .select(external_select), .cyc(cyc), .stb(stb), .we(we),
        .addr(addr), .wdata(wdata), .rdata(external_rdata), .ack(external_ack),
        .port_a_in(external_port_a_in), .port_b_in(external_port_b_in),
        .port_c_in(external_port_c_in),
        .port_a_out(external_port_a_out), .port_b_out(external_port_b_out),
        .port_c_out(external_port_c_out),
        .port_a_oe(external_port_a_oe), .port_b_oe(external_port_b_oe),
        .port_c_upper_oe(external_port_c_upper_oe),
        .port_c_lower_oe(external_port_c_lower_oe),
        .control_word(unused_external_control)
    );

    assign rdata = keyboard_select ? keyboard_rdata :
                   external_select ? external_rdata : 8'hFF;
    assign ack = keyboard_ack | external_ack;

endmodule
