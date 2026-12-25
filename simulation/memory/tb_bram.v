`timescale 1ns/1ps

module tb_bram;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1;

    reg sel16 = 1, cyc16 = 0, stb16 = 0, we16 = 0;
    reg [15:0] addr16 = 0;
    reg [7:0] wdata16 = 0;
    wire [7:0] rdata16;
    wire ack16;

    reg sel32 = 1, cyc32 = 0, stb32 = 0, we32 = 0;
    reg [15:0] addr32 = 0;
    reg [7:0] wdata32 = 0;
    wire [7:0] rdata32;
    wire ack32;

    radio86rk_bram #(.ADDR_WIDTH(14)) ram16 (
        .clk(clk), .reset(reset), .select(sel16), .cyc(cyc16), .stb(stb16),
        .we(we16), .addr(addr16), .wdata(wdata16), .rdata(rdata16), .ack(ack16)
    );

    radio86rk_bram #(.ADDR_WIDTH(15)) ram32 (
        .clk(clk), .reset(reset), .select(sel32), .cyc(cyc32), .stb(stb32),
        .we(we32), .addr(addr32), .wdata(wdata32), .rdata(rdata32), .ack(ack32)
    );

    task write16(input [15:0] a, input [7:0] d);
        begin
            @(negedge clk);
            addr16 = a; wdata16 = d; we16 = 1; cyc16 = 1; stb16 = 1;
            wait (ack16 === 1'b1);
            @(negedge clk);
            cyc16 = 0; stb16 = 0; we16 = 0;
            @(posedge clk); #1;
            if (ack16 !== 1'b0) $fatal(1, "16K RAM ACK did not clear");
        end
    endtask

    task read16(input [15:0] a, input [7:0] expected);
        begin
            @(negedge clk);
            addr16 = a; we16 = 0; cyc16 = 1; stb16 = 1;
            wait (ack16 === 1'b1);
            if (rdata16 !== expected) begin
                $display("FAIL: 16K RAM[%04x] expected %02x got %02x", a, expected, rdata16);
                $fatal(1);
            end
            @(negedge clk);
            cyc16 = 0; stb16 = 0;
            @(posedge clk); #1;
        end
    endtask

    task write32(input [15:0] a, input [7:0] d);
        begin
            @(negedge clk);
            addr32 = a; wdata32 = d; we32 = 1; cyc32 = 1; stb32 = 1;
            wait (ack32 === 1'b1);
            @(negedge clk);
            cyc32 = 0; stb32 = 0; we32 = 0;
            @(posedge clk); #1;
            if (ack32 !== 1'b0) $fatal(1, "32K RAM ACK did not clear");
        end
    endtask

    task read32(input [15:0] a, input [7:0] expected);
        begin
            @(negedge clk);
            addr32 = a; we32 = 0; cyc32 = 1; stb32 = 1;
            wait (ack32 === 1'b1);
            if (rdata32 !== expected) begin
                $display("FAIL: 32K RAM[%04x] expected %02x got %02x", a, expected, rdata32);
                $fatal(1);
            end
            @(negedge clk);
            cyc32 = 0; stb32 = 0;
            @(posedge clk); #1;
        end
    endtask

    initial begin
        #10000;
        $display("FAIL: BRAM test watchdog expired");
        $fatal(1);
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // 16 KiB configuration: first and last valid addresses.
        write16(16'h0000, 8'h12);
        write16(16'h3FFF, 8'hA6);
        read16(16'h0000, 8'h12);
        read16(16'h3FFF, 8'hA6);

        // 0x4000 must not alias to 0x0000 in the 16 KiB configuration.
        @(negedge clk);
        addr16 = 16'h4000; cyc16 = 1; stb16 = 1; we16 = 0;
        repeat (3) begin
            @(posedge clk); #1;
            if (ack16) $fatal(1, "16K RAM incorrectly accepted address 4000h");
        end
        @(negedge clk);
        cyc16 = 0; stb16 = 0;
        @(posedge clk);

        // 32 KiB configuration: first and last valid addresses.
        write32(16'h0000, 8'h34);
        write32(16'h7FFF, 8'h5C);
        read32(16'h0000, 8'h34);
        read32(16'h7FFF, 8'h5C);

        // 0x8000 must not alias to 0x0000 in the 32 KiB configuration.
        @(negedge clk);
        addr32 = 16'h8000; cyc32 = 1; stb32 = 1; we32 = 0;
        repeat (3) begin
            @(posedge clk); #1;
            if (ack32) $fatal(1, "32K RAM incorrectly accepted address 8000h");
        end
        @(negedge clk);
        cyc32 = 0; stb32 = 0;
        @(posedge clk);

        $display("PASS: 16K/32K RAM boundaries, synchronous reads/writes and single-ACK handshake");
        $finish;
    end
endmodule
