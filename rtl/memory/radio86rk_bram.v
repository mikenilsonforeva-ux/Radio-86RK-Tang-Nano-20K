`timescale 1ns/1ps

// Inferred single-port synchronous FPGA RAM with a Wishbone-like handshake.
// ADDR_WIDTH=14 selects 16 KiB; ADDR_WIDTH=15 selects 32 KiB.
// The module only responds to addresses inside its configured low-memory range.
module radio86rk_bram #(
    parameter integer ADDR_WIDTH = 14
) (
    input  wire        clk,
    input  wire        reset,

    input  wire        select,
    input  wire        cyc,
    input  wire        stb,
    input  wire        we,
    input  wire [15:0] addr,
    input  wire [7:0]  wdata,
    output reg  [7:0]  rdata,
    output reg         ack
);

    localparam integer DEPTH = (1 << ADDR_WIDTH);
    localparam [1:0] IDLE = 2'b00;
    localparam [1:0] RESP = 2'b01;
    localparam [1:0] WAIT_DROP = 2'b10;

    reg [7:0] mem [0:DEPTH-1];
    reg [1:0] state;

    wire address_valid;
    assign address_valid = (addr[15:ADDR_WIDTH] == {(16-ADDR_WIDTH){1'b0}});

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            rdata <= 8'h00;
            ack <= 1'b0;
        end else begin
            ack <= 1'b0;
            case (state)
                IDLE: begin
                    if (select && cyc && stb && address_valid) begin
                        if (we)
                            mem[addr[ADDR_WIDTH-1:0]] <= wdata;
                        else
                            rdata <= mem[addr[ADDR_WIDTH-1:0]];
                        state <= RESP;
                    end
                end

                RESP: begin
                    ack <= 1'b1;
                    state <= WAIT_DROP;
                end

                WAIT_DROP: begin
                    // Do not accept the same held request twice. Wait until
                    // the master drops CYC/STB after observing ACK.
                    if (!(cyc && stb))
                        state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
