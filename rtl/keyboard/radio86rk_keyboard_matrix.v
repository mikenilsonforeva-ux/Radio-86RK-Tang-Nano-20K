\`timescale 1ns/1ps

// Radio-86RK D20 keyboard/tape electrical model.
// PA lines are active-low scan outputs; PB rows are pulled high.
// matrix_keys_i[PB_row * 8 + PA_column] represents a closed contact.
// Debounce, key repeat and character translation remain software functions.
module radio86rk_keyboard_matrix (
    input  wire [7:0]  port_a_o,
    input  wire [7:0]  port_a_oe,
    input  wire [63:0] matrix_keys_i,
    input  wire        key_ss_i,
    input  wire        key_us_i,
    input  wire        key_ruslat_i,
    input  wire        tape_input_active_i,
    input  wire [7:0]  port_c_o,
    output reg  [7:0]  port_b_i,
    output wire [7:0]  port_c_i,
    output wire        tape_output_o,
    output wire        ruslat_led_drive_o
);
    integer row;
    integer column;

    always @* begin
        port_b_i = 8'hFF;
        for (row = 0; row < 8; row = row + 1) begin
            for (column = 0; column < 8; column = column + 1) begin
                if (matrix_keys_i[(row * 8) + column] &&
                    port_a_oe[column] && !port_a_o[column]) begin
                    port_b_i[row] = 1'b0;
                end
            end
        end
    end

    // PC5 is shared by the SS modifier contact and cassette input.
    // PC4 is an unused pulled-up input. Modifier contacts are active-low.
    assign port_c_i = {
        ~key_ruslat_i,                         // PC7: RUS/LAT
        ~key_us_i,                             // PC6: US
        ~(key_ss_i | tape_input_active_i),     // PC5: SS / cassette input
        1'b1,                                  // PC4: pulled-up input
        4'b0000
    };

    assign tape_output_o = port_c_o[0];
    // Original board connects PC3 through inverter D9.6 to the LED.
    assign ruslat_led_drive_o = port_c_o[3];
endmodule
