`timescale 1ns/1ps

// Electrical behavior of the Radio-86RK 8x8 keyboard contact matrix.
// pressed_keys[row*8 + column] is 1 while a normally-open key is pressed.
// scan_rows_n is the active-low Port A scan bus from PPI D20.
// columns_n is the active-low Port B return bus with pull-up defaults.
module radio86rk_keyboard_matrix (
    input  wire [63:0] pressed_keys,
    input  wire [7:0]  scan_rows_n,
    output reg  [7:0]  columns_n
);
    integer row;
    integer column;

    always @* begin
        columns_n = 8'hFF;
        for (row = 0; row < 8; row = row + 1) begin
            if (!scan_rows_n[row]) begin
                for (column = 0; column < 8; column = column + 1) begin
                    if (pressed_keys[row*8 + column])
                        columns_n[column] = 1'b0;
                end
            end
        end
    end
endmodule
