`timescale 1ns/1ps

// 2 KiB monitor ROM model. Supply an authorized ROM image through INIT_FILE.
// The repository intentionally does not include the original copyrighted ROM.
module radio86rk_monitor_rom #(
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        reset,
    input  wire        select,
    input  wire        cyc,
    input  wire        stb,
    input  wire [10:0] addr,
    output reg  [7:0]  rdata,
    output reg         ack
);

    localparam [1:0] IDLE = 2'b00;
    localparam [1:0] RESP = 2'b01;
    localparam [1:0] WAIT_DROP = 2'b10;

    reg [7:0] rom [0:2047];
    reg [1:0] state;

    initial begin
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, rom);
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            rdata <= 8'h00;
            ack <= 1'b0;
        end else begin
            ack <= 1'b0;
            case (state)
                IDLE: begin
                    if (select && cyc && stb) begin
                        rdata <= rom[addr];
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
