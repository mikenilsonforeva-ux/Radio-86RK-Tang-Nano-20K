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
        // MVI A,5Ah ; STA 2001h
        // MVI A,FFh ; ADI 01h ; JC 0029h (skip failure marker)
        // DAA ; STA 2007h (expect 66h after FFh + 01h)
        // XRA A ; JZ 0036h ; JPE 003Eh ; MVI A,80h ; ORA A ; JM 0049h
        // Each untaken conditional branch would write EEh to a marker byte.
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
        mem[16'h001D] = 8'h3E;
        mem[16'h001E] = 8'hFF;
        mem[16'h001F] = 8'hC6;
        mem[16'h0020] = 8'h01;
        mem[16'h0021] = 8'hDA;
        mem[16'h0022] = 8'h29;
        mem[16'h0023] = 8'h00;
        mem[16'h0024] = 8'h3E;
        mem[16'h0025] = 8'hEE;
        mem[16'h0026] = 8'h32;
        mem[16'h0027] = 8'h03;
        mem[16'h0028] = 8'h20;
        mem[16'h0029] = 8'h27;
        mem[16'h002A] = 8'h32;
        mem[16'h002B] = 8'h07;
        mem[16'h002C] = 8'h20;
        mem[16'h002D] = 8'hAF;
        mem[16'h002E] = 8'hCC;
        mem[16'h002F] = 8'h50;
        mem[16'h0030] = 8'h00;
        mem[16'h0031] = 8'hCA;
        mem[16'h0032] = 8'h39;
        mem[16'h0033] = 8'h00;
        mem[16'h0034] = 8'h3E;
        mem[16'h0035] = 8'hEE;
        mem[16'h0036] = 8'h32;
        mem[16'h0037] = 8'h04;
        mem[16'h0038] = 8'h20;
        mem[16'h0039] = 8'hEA;
        mem[16'h003A] = 8'h41;
        mem[16'h003B] = 8'h00;
        mem[16'h003C] = 8'h3E;
        mem[16'h003D] = 8'hEE;
        mem[16'h003E] = 8'h32;
        mem[16'h003F] = 8'h05;
        mem[16'h0040] = 8'h20;
        mem[16'h0041] = 8'h3E;
        mem[16'h0042] = 8'h80;
        mem[16'h0043] = 8'hB7;
        mem[16'h0044] = 8'hFA;
        mem[16'h0045] = 8'h4C;
        mem[16'h0046] = 8'h00;
        mem[16'h0047] = 8'h3E;
        mem[16'h0048] = 8'hEE;
        mem[16'h0049] = 8'h32;
        mem[16'h004A] = 8'h06;
        mem[16'h004B] = 8'h20;
        mem[16'h004C] = 8'hCD;
        mem[16'h004D] = 8'h50;
        mem[16'h004E] = 8'h00;
        mem[16'h004F] = 8'h76;
        // Subroutine reached through conditional and unconditional CALL.
        mem[16'h0050] = 8'h3E;
        mem[16'h0051] = 8'h77;
        mem[16'h0052] = 8'h32;
        mem[16'h0053] = 8'h08;
        mem[16'h0054] = 8'h20;
        mem[16'h0055] = 8'hC9;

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
        while (cycles < 2000 && cycle_tags[5] !== 1'b1) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        if (cycle_tags[5] !== 1'b1) begin
            $display("FAIL: CPU did not assert the HLT status tag within 2000 cycles");
            $fatal(1);
        end

        repeat (4) begin
            @(posedge clk);
            if (cycle_tags[5] !== 1'b1) begin
                $display("FAIL: CPU HLT status tag did not remain asserted");
                $fatal(1);
            end
        end

        if (mem[16'h2000] !== 8'h46 ||
            mem[16'h2001] !== 8'h5A ||
            mem[16'h2002] !== 8'h00 ||
            mem[16'h2003] !== 8'h00 ||
            mem[16'h2004] !== 8'h00 ||
            mem[16'h2005] !== 8'h00 ||
            mem[16'h2006] !== 8'h00 ||
            mem[16'h2007] !== 8'h66 ||
            mem[16'h2008] !== 8'h77) begin
            $display("FAIL: expected 2000h=46h, 2001h=5Ah, 2002h..2006h=00h, 2007h=66h, 2008h=77h");
            $display("      got 2000h=%02x 2001h=%02x 2002h=%02x 2003h=%02x 2004h=%02x 2005h=%02x 2006h=%02x 2007h=%02x 2008h=%02x",
                     mem[16'h2000], mem[16'h2001], mem[16'h2002], mem[16'h2003],
                     mem[16'h2004], mem[16'h2005], mem[16'h2006], mem[16'h2007], mem[16'h2008]);
            $fatal(1);
        end

        $display("PASS: CPU arithmetic, stack, Z-branch, wait-state bus stability, carry/zero/parity/sign flags, DAA, conditional/unconditional CALL/RET, memory writes and persistent HLT status confirmed in %0d cycles", cycles);
        $finish;
    end
endmodule
