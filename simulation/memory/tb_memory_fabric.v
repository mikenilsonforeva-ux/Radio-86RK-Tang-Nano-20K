`timescale 1ns/1ps

module tb_memory_fabric;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;

    reg cpu_cyc = 0, cpu_stb = 0, cpu_we = 0;
    reg [15:0] cpu_addr = 0;
    reg [7:0] cpu_wdata = 0;
    wire [7:0] cpu_rdata;
    wire cpu_ack;

    reg dma_req = 0, dma_we = 0;
    reg [15:0] dma_addr = 0;
    reg [7:0] dma_wdata = 0;
    wire [7:0] dma_rdata;
    wire dma_ack;

    wire busy;
    wire owner_dma;

    radio86rk_memory_fabric #(.RAM_ADDR_WIDTH(14)) dut (
        .clk(clk), .reset(reset),
        .cpu_cyc(cpu_cyc), .cpu_stb(cpu_stb), .cpu_we(cpu_we),
        .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata),
        .cpu_rdata(cpu_rdata), .cpu_ack(cpu_ack),
        .dma_req(dma_req), .dma_we(dma_we), .dma_addr(dma_addr),
        .dma_wdata(dma_wdata), .dma_rdata(dma_rdata), .dma_ack(dma_ack),
        .busy(busy), .owner_dma(owner_dma)
    );

    initial begin
        #10000;
        $display("FAIL: memory fabric watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Simultaneous requests: DMA writes first, CPU read waits behind it.
        cpu_cyc = 1; cpu_stb = 1; cpu_we = 0; cpu_addr = 16'h0100;
        dma_req = 1; dma_we = 1; dma_addr = 16'h0100; dma_wdata = 8'h5A;

        wait (owner_dma === 1'b1);
        repeat (2) begin
            @(posedge clk); #1;
            if (cpu_ack) $fatal(1, "CPU received ACK while DMA owned memory");
        end

        wait (dma_ack === 1'b1);
        if (cpu_ack) $fatal(1, "CPU ACK overlapped DMA ACK");
        @(negedge clk);
        dma_req = 0;

        wait (cpu_ack === 1'b1);
        if (cpu_rdata !== 8'h5A) begin
            $display("FAIL: CPU read expected 5Ah after DMA write, got %02x", cpu_rdata);
            $fatal(1);
        end
        @(negedge clk);
        cpu_cyc = 0; cpu_stb = 0;

        // CPU write/read round trip through arbiter and synchronous BRAM.
        @(negedge clk);
        cpu_cyc = 1; cpu_stb = 1; cpu_we = 1;
        cpu_addr = 16'h0123; cpu_wdata = 8'hA6;
        wait (cpu_ack === 1'b1);
        @(negedge clk);
        cpu_cyc = 0; cpu_stb = 0; cpu_we = 0;

        @(negedge clk);
        cpu_cyc = 1; cpu_stb = 1; cpu_we = 0; cpu_addr = 16'h0123;
        wait (cpu_ack === 1'b1);
        if (cpu_rdata !== 8'hA6) begin
            $display("FAIL: CPU read expected A6h, got %02x", cpu_rdata);
            $fatal(1);
        end
        @(negedge clk);
        cpu_cyc = 0; cpu_stb = 0;

        // DMA can read the same location and receives its own ACK/data.
        @(negedge clk);
        dma_req = 1; dma_we = 0; dma_addr = 16'h0123;
        wait (dma_ack === 1'b1);
        if (dma_rdata !== 8'hA6) begin
            $display("FAIL: DMA read expected A6h, got %02x", dma_rdata);
            $fatal(1);
        end
        @(negedge clk);
        dma_req = 0;

        wait (busy === 1'b0);
        $display("PASS: CPU/DMA shared BRAM writes, reads, DMA priority and CPU stall/resume");
        $finish;
    end
endmodule
