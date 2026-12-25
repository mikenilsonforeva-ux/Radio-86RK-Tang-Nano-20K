`timescale 1ns/1ps

module tb_keyboard_matrix;
    reg [63:0] pressed_keys;
    reg [7:0] scan_rows_n;
    wire [7:0] columns_n;

    radio86rk_keyboard_matrix dut (
        .pressed_keys(pressed_keys),
        .scan_rows_n(scan_rows_n),
        .columns_n(columns_n)
    );

    initial begin
        pressed_keys = 64'h0;
        scan_rows_n = 8'hFF;
        #1;
        if (columns_n !== 8'hFF) $fatal(1, "Unpressed matrix must read all ones");

        // Row 7 has keys in columns 2 and 4; row 1 has a key in column 5.
        pressed_keys[7*8 + 2] = 1'b1;
        pressed_keys[7*8 + 4] = 1'b1;
        pressed_keys[1*8 + 5] = 1'b1;

        scan_rows_n = 8'h7F; // Select row 7 only.
        #1;
        if (columns_n !== 8'hEB)
            $fatal(1, "Row 7 scan mismatch: expected EB, got %02h", columns_n);

        scan_rows_n = 8'hFD; // Select row 1 only.
        #1;
        if (columns_n !== 8'hDF)
            $fatal(1, "Row 1 scan mismatch: expected DF, got %02h", columns_n);

        scan_rows_n = 8'hFF; // No active scan line.
        #1;
        if (columns_n !== 8'hFF)
            $fatal(1, "Inactive scan must leave pull-ups high");

        // Two active rows combine as diode-isolated low returns.
        scan_rows_n = 8'h7D;
        #1;
        if (columns_n !== 8'hCB)
            $fatal(1, "Multiple-row scan mismatch: expected CB, got %02h", columns_n);

        $display("PASS: 8x8 active-low keyboard matrix, pull-ups, row scan and diode-isolated returns");
        $finish;
    end
endmodule
