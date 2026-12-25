`timescale 1ns/1ps

module tb_bus_arbiter;
    reg clk = 0;
    always #5 clk = ~clk;

    reg reset = 1;

    reg cpu_cyc = 0;
    reg cpu_stb = 0;
    reg cpu_we = 0;
    reg [15:0] cpu_addr = 16'h0000;
    reg [7:0] cpu_wdata = 8'h00;
    wire [7:0] cpu_rdata;
    wire cpu_ack;

    reg dma_req = 0;
    reg dma_we = 0;
    reg [15:0] dma_addr = 16'h0000;
    reg [7:0] dma_wdata = 8'h00;
    wire [7:0] dma_rdata;
    wire dma_ack;

    wire slave_cyc;
    wire slave_stb;
    wire slave_we;
    wire [15:0] slave_addr;
    wire [7:0] slave_wdata;
    wire [7:0] slave_rdata;
    wire slave_ack;

    reg slave_allow = 0;
    wire busy;
    wire owner_dma;

    integer dma_ack_count = 0;
    integer cpu_ack_count = 0;

    radio86rk_bus_arbiter dut (
        .clk(clk),
        .reset(reset),
        .cpu_cyc(cpu_cyc),
        .cpu_stb(cpu_stb),
        .cpu_we(cpu_we),
        .cpu_addr(cpu_addr),
        .cpu_wdata(cpu_wdata),
        .cpu_rdata(cpu_rdata),
        .cpu_ack(cpu_ack),
        .dma_req(dma_req),
        .dma_we(dma_we),
        .dma_addr(dma_addr),
        .dma_wdata(dma_wdata),
        .dma_rdata(dma_rdata),
        .dma_ack(dma_ack),
        .slave_cyc(slave_cyc),
        .slave_stb(slave_stb),
        .slave_we(slave_we),
        .slave_addr(slave_addr),
        .slave_wdata(slave_wdata),
        .slave_rdata(slave_rdata),
        .slave_ack(slave_ack),
        .busy(busy),
        .owner_dma(owner_dma)
    );

    assign slave_ack = slave_cyc && slave_stb && slave_allow;
    assign slave_rdata = slave_addr[7:0] ^ 8'h5A;

    always @(posedge clk) begin
        if (!reset && dma_ack)
            dma_ack_count = dma_ack_count + 1;
        if (!reset && cpu_ack)
            cpu_ack_count = cpu_ack_count + 1;
    end

    initial begin
        #5000;
        $display("FAIL: bus arbiter watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Both masters request simultaneously: DMA must win.
        cpu_cyc = 1;
        cpu_stb = 1;
        cpu_addr = 16'h1000;
        cpu_we = 0;

        dma_req = 1;
        dma_addr = 16'h2000;
        dma_we = 1;
        dma_wdata = 8'hA5;

        @(posedge clk);
        #1;
        if (!busy || !owner_dma || slave_addr !== 16'h2000 ||
            !slave_we || slave_wdata !== 8'hA5) begin
            $display("FAIL: DMA did not receive priority or its request was not latched");
            $fatal(1);
        end
        if (cpu_ack || dma_ack) begin
            $display("FAIL: ACK asserted before slave acceptance");
            $fatal(1);
        end

        // Hold the slave off for three cycles. DMA ownership and its
        // captured request must remain stable while the CPU waits.
        dma_addr = 16'h3000;
        dma_wdata = 8'h5A;
        repeat (3) begin
            @(posedge clk);
            #1;
            if (!busy || !owner_dma || slave_addr !== 16'h2000 ||
                slave_wdata !== 8'hA5 || cpu_ack || dma_ack) begin
                $display("FAIL: arbiter changed DMA transaction during wait state");
                $fatal(1);
            end
        end

        // Accept DMA transaction.
        @(negedge clk);
        slave_allow = 1;
        @(posedge clk);
        if (!dma_ack || cpu_ack) begin
            $display("FAIL: ACK was not routed exclusively to DMA");
            $fatal(1);
        end
        @(negedge clk);
        dma_req = 0;
        slave_allow = 0;

        // CPU request was held throughout DMA and must now be serviced.
        @(posedge clk);
        #1;
        if (!busy || owner_dma || slave_addr !== 16'h1000 || slave_we) begin
            $display("FAIL: CPU did not receive the bus after DMA completed");
            $fatal(1);
        end

        repeat (2) begin
            @(posedge clk);
            #1;
            if (!busy || owner_dma || slave_addr !== 16'h1000 || cpu_ack) begin
                $display("FAIL: CPU transaction changed during wait state");
                $fatal(1);
            end
        end

        @(negedge clk);
        slave_allow = 1;
        @(posedge clk);
        if (!cpu_ack || dma_ack || cpu_rdata !== 8'h5A) begin
            $display("FAIL: CPU ACK/data routing incorrect");
            $fatal(1);
        end

        @(negedge clk);
        cpu_cyc = 0;
        cpu_stb = 0;
        slave_allow = 0;

        @(posedge clk);
        #1;
        if (busy || slave_cyc || slave_stb) begin
            $display("FAIL: arbiter did not return to IDLE");
            $fatal(1);
        end
        if (dma_ack_count != 1 || cpu_ack_count != 1) begin
            $display("FAIL: expected one ACK per master, got DMA=%0d CPU=%0d",
                     dma_ack_count, cpu_ack_count);
            $fatal(1);
        end

        $display("PASS: DMA priority, request latching, wait states, ACK routing and CPU resumption");
        $finish;
    end
endmodule
