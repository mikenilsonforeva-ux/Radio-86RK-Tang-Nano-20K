`timescale 1ns/1ps

module tb_cpu_smoke;
    reg clk = 0;
    always #10 clk = ~clk;

    reg reset = 1;
    reg cpu_enable = 1;
    reg irq = 0;

    wire [15:0] bus_addr;
    wire [7:0] bus_wdata;
    reg  [7:0] bus_rdata;
    wire bus_req;
    wire bus_we;
    reg bus_ack;
    wire [5:0] cycle_tags;
    wire interrupt_enable;

    reg [7:0] mem [0:65535];
    integer i;
    integer cycles;

    radio86rk_cpu dut (
        .clk(clk),
        .reset(reset),
        .cpu_enable(cpu_enable),
        .irq(irq),
        .bus_addr(bus_addr),
        .bus_wdata(bus_wdata),
        .bus_rdata(bus_rdata),
        .bus_req(bus_req),
        .bus_we(bus_we),
        .bus_ack(bus_ack),
        .cycle_tags(cycle_tags),
        .interrupt_enable(interrupt_enable)
    );

    // Simple zero-wait-state unified memory model.
    always @* begin
        bus_rdata = mem[bus_addr];
        bus_ack = bus_req;
    end

    always @(posedge clk) begin
        if (!reset && bus_req && bus_we && bus_ack)
            mem[bus_addr] <= bus_wdata;
    end

    initial begin
        #100000;
        $display("FAIL: simulation watchdog expired");
        $fatal(1);
    end

    initial begin
        for (i = 0; i < 65536; i = i + 1)
            mem[i] = 8'h00;

        // MVI A,42h ; STA 2000h ; HLT
        mem[16'h0000] = 8'h3E;
        mem[16'h0001] = 8'h42;
        mem[16'h0002] = 8'h32;
        mem[16'h0003] = 8'h00;
        mem[16'h0004] = 8'h20;
        mem[16'h0005] = 8'h76;

        repeat (8) @(posedge clk);
        reset = 0;

        cycles = 0;
        while (cycles < 2000 && mem[16'h2000] !== 8'h42) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        if (mem[16'h2000] !== 8'h42) begin
            $display("FAIL: expected RAM[2000h]=42h, got %02x", mem[16'h2000]);
            $fatal(1);
        end

        $display("PASS: CPU fetched instructions and wrote 42h to 2000h in %0d cycles", cycles);
        $finish;
    end
endmodule
