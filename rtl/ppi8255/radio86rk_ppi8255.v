`timescale 1ns/1ps

// Memory-mapped, mode-0-compatible 8255/КР580ИК55 register core.
// This is a synchronous FPGA peripheral with a single-cycle ACK pulse.
// Mode 1/2 handshake operation is not implemented; mode bits are retained
// so software-visible direction/control programming remains deterministic.
module radio86rk_ppi8255 (
    input  wire       clk,
    input  wire       reset,

    input  wire       select,
    input  wire       cyc,
    input  wire       stb,
    input  wire       we,
    input  wire [1:0] addr,
    input  wire [7:0] wdata,
    output reg  [7:0] rdata,
    output reg        ack,

    input  wire [7:0] port_a_in,
    input  wire [7:0] port_b_in,
    input  wire [7:0] port_c_in,
    output wire [7:0] port_a_out,
    output wire [7:0] port_b_out,
    output wire [7:0] port_c_out,
    output wire       port_a_oe,
    output wire       port_b_oe,
    output wire [1:0] port_c_upper_oe,
    output wire [1:0] port_c_lower_oe,
    output wire [7:0] control_word
);

    localparam [1:0] REG_PA = 2'b00;
    localparam [1:0] REG_PB = 2'b01;
    localparam [1:0] REG_PC = 2'b10;
    localparam [1:0] REG_CTRL = 2'b11;

    localparam [1:0] IDLE = 2'b00;
    localparam [1:0] RESP = 2'b01;
    localparam [1:0] WAIT_DROP = 2'b10;

    reg [1:0] state;
    reg [7:0] pa_latch;
    reg [7:0] pb_latch;
    reg [7:0] pc_latch;
    reg [7:0] ctrl;

    wire pa_input;
    wire pb_input;
    wire pc_upper_input;
    wire pc_lower_input;

    assign pa_input       = ctrl[4];
    assign pc_upper_input = ctrl[3];
    assign pb_input       = ctrl[1];
    assign pc_lower_input = ctrl[0];

    assign port_a_out = pa_latch;
    assign port_b_out = pb_latch;
    assign port_c_out = pc_latch;

    assign port_a_oe = ~pa_input;
    assign port_b_oe = ~pb_input;
    assign port_c_upper_oe = {2{~pc_upper_input}};
    assign port_c_lower_oe = {2{~pc_lower_input}};
    assign control_word = ctrl;

    function [7:0] read_port_c;
        input [7:0] external_value;
        input [7:0] output_latch;
        input upper_is_input;
        input lower_is_input;
        begin
            read_port_c[7:4] = upper_is_input ? external_value[7:4] : output_latch[7:4];
            read_port_c[3:0] = lower_is_input ? external_value[3:0] : output_latch[3:0];
        end
    endfunction

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            rdata <= 8'h00;
            ack <= 1'b0;
            pa_latch <= 8'h00;
            pb_latch <= 8'h00;
            pc_latch <= 8'h00;
            ctrl <= 8'h9B; // Mode 0, all ports input after hardware reset.
        end else begin
            ack <= 1'b0;
            case (state)
                IDLE: begin
                    if (select && cyc && stb) begin
                        if (we) begin
                            case (addr)
                                REG_PA: pa_latch <= wdata;
                                REG_PB: pb_latch <= wdata;
                                REG_PC: pc_latch <= wdata;
                                REG_CTRL: begin
                                    if (wdata[7]) begin
                                        ctrl <= wdata;
                                        // 8255 mode-set command resets all output latches.
                                        pa_latch <= 8'h00;
                                        pb_latch <= 8'h00;
                                        pc_latch <= 8'h00;
                                    end else begin
                                        // Bit Set/Reset command addresses one Port C bit.
                                        pc_latch[wdata[3:1]] <= wdata[0];
                                    end
                                end
                                default: begin end
                            endcase
                        end else begin
                            case (addr)
                                REG_PA: rdata <= pa_input ? port_a_in : pa_latch;
                                REG_PB: rdata <= pb_input ? port_b_in : pb_latch;
                                REG_PC: rdata <= read_port_c(port_c_in, pc_latch,
                                                             pc_upper_input, pc_lower_input);
                                REG_CTRL: rdata <= ctrl;
                                default: rdata <= 8'hFF;
                            endcase
                        end
                        state <= RESP;
                    end
                end

                RESP: begin
                    ack <= 1'b1;
                    state <= WAIT_DROP;
                end

                WAIT_DROP: begin
                    if (!(cyc && stb))
                        state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
