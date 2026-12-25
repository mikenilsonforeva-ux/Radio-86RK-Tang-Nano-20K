`timescale 1ns/1ps

// Single-slave arbiter for the Radio-86RK unified memory/peripheral bus.
// DMA has priority over the CPU. The selected master's request is latched
// until the slave acknowledges the transaction.
module radio86rk_bus_arbiter (
    input  wire        clk,
    input  wire        reset,

    input  wire        cpu_cyc,
    input  wire        cpu_stb,
    input  wire        cpu_we,
    input  wire [15:0] cpu_addr,
    input  wire [7:0]  cpu_wdata,
    output wire [7:0]  cpu_rdata,
    output wire        cpu_ack,

    input  wire        dma_req,
    input  wire        dma_we,
    input  wire [15:0] dma_addr,
    input  wire [7:0]  dma_wdata,
    output wire [7:0]  dma_rdata,
    output wire        dma_ack,

    output wire        slave_cyc,
    output wire        slave_stb,
    output wire        slave_we,
    output wire [15:0] slave_addr,
    output wire [7:0]  slave_wdata,
    input  wire [7:0]  slave_rdata,
    input  wire        slave_ack,

    output wire        busy,
    output wire        owner_dma
);

    localparam [1:0] IDLE = 2'b00;
    localparam [1:0] CPU  = 2'b01;
    localparam [1:0] DMA  = 2'b10;

    reg [1:0] state;
    reg [15:0] addr_q;
    reg [7:0] wdata_q;
    reg we_q;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            addr_q <= 16'h0000;
            wdata_q <= 8'h00;
            we_q <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    if (dma_req) begin
                        state <= DMA;
                        addr_q <= dma_addr;
                        wdata_q <= dma_wdata;
                        we_q <= dma_we;
                    end else if (cpu_cyc && cpu_stb) begin
                        state <= CPU;
                        addr_q <= cpu_addr;
                        wdata_q <= cpu_wdata;
                        we_q <= cpu_we;
                    end
                end

                CPU: begin
                    if (slave_ack)
                        state <= IDLE;
                end

                DMA: begin
                    if (slave_ack)
                        state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

    assign busy       = (state != IDLE);
    assign owner_dma  = (state == DMA);

    assign slave_cyc  = busy;
    assign slave_stb  = busy;
    assign slave_we   = we_q;
    assign slave_addr = addr_q;
    assign slave_wdata = wdata_q;

    assign cpu_rdata = slave_rdata;
    assign dma_rdata = slave_rdata;
    assign cpu_ack   = (state == CPU) && slave_ack;
    assign dma_ack   = (state == DMA) && slave_ack;

endmodule
