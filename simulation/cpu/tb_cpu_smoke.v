`timescale 1ns/1ps

module tb_cpu_smoke;
    reg clk = 0;
    always #10 clk = ~clk;

    reg reset = 1;
    reg cpu_enable = 1;
    reg irq = 0;
    reg bus_ready = 0;

    wire [15:0] bus_addr;
    wire [7:0] bus_wdata;
    wire [7:0] bus_rdata;
    wire bus_req;
    wire bus_we;
    wire bus_ack;
    wire [5:0] cycle_tags;
    wire interrupt_enable;

    reg [7:0] mem [0:65535];
    integer i;
    integer cycles;
    reg [15:0] stalled_addr;
    reg [7:0] stalled_wdata;
    reg stalled_we;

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

    // Unified-memory model with an externally controlled READY/ACK.
    assign bus_rdata = mem[bus_addr];
    assign bus_ack = bus_req & bus_ready;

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

        // LXI SP,FF00h
        // MVI A,12h ; MVI B,34h ; ADD B ; PUSH PSW
        // MVI A,00h ; POP PSW ; STA 2000h
        // XRA A ; JZ 0018h (skip MVI A,99h and STA 2002h)
        // MVI A,99h ; STA 2002h
        // MVI A,5Ah ; STA 2001h ; HLT
        mem[16'h0000] = 8'h31;
        mem[16'h0001] = 8'h00;
        mem[16'h0002] = 8'hFF;
        mem[16'h0003] = 8'h3E;
        mem[16'h0004] = 8'h12;
        mem[16'h0005] = 8'h06;
        mem[16'h0006] = 8'h34;
        mem[16'h0007] = 8'h80;
        mem[16'h0008] = 8'hF5;
        mem[16'h0009] = 8'h3E;
        mem[16'h000A] = 8'h00;
        mem[16'h000B] = 8'hF1;
        mem[16'h000C] = 8'h32;
        mem[16'h000D] = 8'h00;
        mem[16'h000E] = 8'h20;
        mem[16'h000F] = 8'hAF;
        mem[16'h0010] = 8'hCA;
        mem[16'h0011] = 8'h18;
        mem[16'h0012] = 8'h00;
        mem[16'h0013] = 8'h3E;
        mem[16'h0014] = 8'h99;
        mem[16'h0015] = 8'h32;
        mem[16'h0016] = 8'h02;
        mem[16'h0017] = 8'h20;
        mem[16'h0018] = 8'h3E;
        mem[16'h0019] = 8'h5A;
        mem[16'h001A] = 8'h32;
        mem[16'h001B] = 8'h01;
        mem[16'h001C] = 8'h20;
        mem[16'h001D] = 8'h76;

        repeat (8) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Deliberately stall the first bus cycle. Address/control/data must
        // remain stable until ACK is returned.
        wait (bus_req === 1'b1);
        stalled_addr = bus_addr;
        stalled_wdata = bus_wdata;
        stalled_we = bus_we;

        repeat (4) begin
            @(negedge clk);
            if (bus_req !== 1'b1 ||
                bus_addr !== stalled_addr ||
                bus_we !== stalled_we ||
                (stalled_we && bus_wdata !== stalled_wdata)) begin
                $display("FAIL: CPU bus request changed while waiting for ACK");
                $fatal(1);
            end
        end

        bus_ready = 1;

        // Wait for the core's HLT cycle tag, not merely the last memory write.
        cycles = 0;
        while (cycles < 2000 && !(cycle_tags[5] === 1'b1 && bus_req === 1'b0)) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        if (cycle_tags[5] !== 1'b1 || bus_req !== 1'b0) begin
            $display("FAIL: CPU did not finish the HLT fetch and stop issuing bus cycles within 2000 cycles");
            $fatal(1);
        end

        repeat (4) begin
            @(posedge clk);
            if (bus_req !== 1'b0) begin
                $display("FAIL: CPU issued a new bus request after HLT");
                $fatal(1);
            end
        end

        if (mem[16'h2000] !== 8'h46 ||
            mem[16'h2001] !== 8'h5A ||
            mem[16'h2002] !== 8'h00) begin
            $display("FAIL: expected RAM[2000h]=46h, RAM[2001h]=5Ah, RAM[2002h]=00h; got %02x, %02x, %02x",
                     mem[16'h2000], mem[16'h2001], mem[16'h2002]);
            $fatal(1);
        end

        $display("PASS: CPU arithmetic, stack, Z-branch, wait-state bus stability, memory writes and stable HLT state confirmed in %0d cycles", cycles);
        $finish;
    end
endmodule
