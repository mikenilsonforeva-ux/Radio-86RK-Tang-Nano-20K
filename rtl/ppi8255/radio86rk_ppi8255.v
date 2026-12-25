`timescale 1ns/1ps

// КР580ИК55 / Intel 8255-compatible PPI, Mode 0 foundation.
// Implements ports A/B/C, mode-set control word and bit set/reset (BSR).
// Modes 1 and 2 / handshake signalling are intentionally not implemented yet.
// Register offsets: 0=PA, 1=PB, 2=PC, 3=control.
module radio86rk_ppi8255 (
    input  wire       clk,
    input  wire       reset,

    // Simple synchronous bus slave interface.
    input  wire       cyc,
    input  wire       stb,
    input  wire       we,
    input  wire [1:0] addr,
    input  wire [7:0] wdata,
    output reg  [7:0] rdata,
    output reg        ack,

    // External pin levels.
    input  wire [7:0] port_a_i,
    input  wire [7:0] port_b_i,
    input  wire [7:0] port_c_i,

    // Output latches and per-bit output enables.
    output reg  [7:0] port_a_o,
    output reg  [7:0] port_b_o,
    output reg  [7:0] port_c_o,
    output wire [7:0] port_a_oe,
    output wire [7:0] port_b_oe,
    output wire [7:0] port_c_oe,

    // Exposed control word is useful for system-level diagnostics.
    output reg  [7:0] control_word
);

    localparam [1:0] IDLE      = 2'b00;
    localparam [1:0] RESP      = 2'b01;
    localparam [1:0] WAIT_DROP = 2'b10;

    reg [1:0] state;
    reg [7:0] port_c_latch;

    wire pa_input = control_word[4];
    wire pb_input = control_word[1];
    wire pc_upper_input = control_word[3];
    wire pc_lower_input = control_word[0];

    assign port_a_oe = {8{!pa_input}};
    assign port_b_oe = {8{!pb_input}};
    assign port_c_oe = {{4{!pc_upper_input}}, {4{!pc_lower_input}}};

    function [7:0] read_port_c;
        input [7:0] external_value;
        input [7:0] output_latch;
        input upper_input;
        input lower_input;
        begin
            read_port_c[7:4] = upper_input ? external_value[7:4] : output_latch[7:4];
            read_port_c[3:0] = lower_input ? external_value[3:0] : output_latch[3:0];
        end
    endfunction

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state        <= IDLE;
            rdata        <= 8'h00;
            ack           <= 1'b0;
            port_a_o      <= 8'h00;
            port_b_o      <= 8'h00;
            port_c_latch  <= 8'h00;
            port_c_o      <= 8'h00;
            // 8255 reset: all ports are inputs, Mode 0.
            control_word  <= 8'h9B;
        end else begin
            ack <= 1'b0;
            case (state)
                IDLE: begin
                    if (cyc && stb) begin
                        if (we) begin
                            case (addr)
                                2'b00: port_a_o <= wdata;
                                2'b01: port_b_o <= wdata;
                                2'b10: begin
                                    port_c_latch <= wdata;
                                    port_c_o <= wdata;
                                end
                                2'b11: begin
                                    if (wdata[7]) begin
                                        // Mode-set: store the full word. This
                                        // implementation supports Mode 0 only.
                                        control_word <= wdata;
                                        // A mode-set command resets all output latches.
                                        port_a_o <= 8'h00;
                                        port_b_o <= 8'h00;
                                        port_c_latch <= 8'h00;
                                        port_c_o <= 8'h00;
                                    end else begin
                                        // BSR: D3:D1 select PC bit, D0 sets
                                        // (1) or resets (0) that bit.
                                        case (wdata[3:1])
                                            3'd0: begin port_c_latch[0] <= wdata[0]; port_c_o[0] <= wdata[0]; end
                                            3'd1: begin port_c_latch[1] <= wdata[0]; port_c_o[1] <= wdata[0]; end
                                            3'd2: begin port_c_latch[2] <= wdata[0]; port_c_o[2] <= wdata[0]; end
                                            3'd3: begin port_c_latch[3] <= wdata[0]; port_c_o[3] <= wdata[0]; end
                                            3'd4: begin port_c_latch[4] <= wdata[0]; port_c_o[4] <= wdata[0]; end
                                            3'd5: begin port_c_latch[5] <= wdata[0]; port_c_o[5] <= wdata[0]; end
                                            3'd6: begin port_c_latch[6] <= wdata[0]; port_c_o[6] <= wdata[0]; end
                                            3'd7: begin port_c_latch[7] <= wdata[0]; port_c_o[7] <= wdata[0]; end
                                        endcase
                                    end
                                end
                            endcase
                        end else begin
                            case (addr)
                                2'b00: rdata <= pa_input ? port_a_i : port_a_o;
                                2'b01: rdata <= pb_input ? port_b_i : port_b_o;
                                2'b10: rdata <= read_port_c(port_c_i, port_c_latch,
                                                           pc_upper_input, pc_lower_input);
                                2'b11: rdata <= control_word;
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
                    // One ACK per held bus request.
                    if (!(cyc && stb))
                        state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
