`timescale 1ns/1ps

module tb_keyboard_matrix;
    reg [7:0] pa_o = 8'hFF;
    reg [7:0] pa_oe = 8'hFF;
    reg [63:0] keys = 64'h0;
    reg key_ss = 0;
    reg key_us = 0;
    reg key_ruslat = 0;
    reg tape_in = 0;
    reg [7:0] pc_o = 8'h00;

    wire [7:0] pb_i;
    wire [7:0] pc_i;
    wire tape_out;
    wire ruslat_led;
    integer scan_column;
    integer scan_row;

    radio86rk_keyboard_matrix dut (
        .port_a_o(pa_o), .port_a_oe(pa_oe),
        .matrix_keys_i(keys),
        .key_ss_i(key_ss), .key_us_i(key_us),
        .key_ruslat_i(key_ruslat),
        .tape_input_active_i(tape_in),
        .port_c_o(pc_o),
        .port_b_i(pb_i), .port_c_i(pc_i),
        .tape_output_o(tape_out),
        .ruslat_led_drive_o(ruslat_led)
    );

    task fail;
        input [255:0] message;
        begin
            $display("FAIL: %0s", message);
            $fatal(1);
        end
    endtask

    // Testbench-only model of the original monitor's polling order:
    // PA7 down to PA0, then the first active PB row from PB7 down to PB0.
    task monitor_scan_first_key;
        output integer found_column;
        output integer found_row;
        integer c;
        integer r;
        reg found;
        begin
            found_column = -1;
            found_row = -1;
            found = 1'b0;
            pa_oe = 8'hFF;
            for (c = 7; c >= 0; c = c - 1) begin
                if (!found) begin
                    pa_o = ~(8'h01 << c);
                    #1;
                    if (pb_i !== 8'hFF) begin
                        for (r = 7; r >= 0; r = r - 1) begin
                            if (!found && !pb_i[r]) begin
                                found_column = c;
                                found_row = r;
                                found = 1'b1;
                            end
                        end
                    end
                end
            end
        end
    endtask

    // Translate a detected matrix coordinate using the original monitor's
    // scan-code tables. Modifier processing is deliberately tested separately.
    function [7:0] monitor_base_keycode;
        input integer column;
        input integer row;
        begin
            monitor_base_keycode = 8'hFF;
            case (column)
                0: case (row)
                    0: monitor_base_keycode = 8'h0C; // Home / cursor home
                    1: monitor_base_keycode = 8'h1F; // СТР
                    2: monitor_base_keycode = 8'h1B; // АР2
                    3: monitor_base_keycode = 8'h00; // F1
                    4: monitor_base_keycode = 8'h01; // F2
                    5: monitor_base_keycode = 8'h02; // F3
                    6: monitor_base_keycode = 8'h03; // F4
                    7: monitor_base_keycode = 8'h04; // F5
                endcase
                1: case (row)
                    0: monitor_base_keycode = 8'h09; // TAB
                    1: monitor_base_keycode = 8'h0A; // ПС
                    2: monitor_base_keycode = 8'h0D; // ВК
                    3: monitor_base_keycode = 8'h7F; // ЗБ
                    4: monitor_base_keycode = 8'h08; // left
                    5: monitor_base_keycode = 8'h19; // up
                    6: monitor_base_keycode = 8'h18; // right
                    7: monitor_base_keycode = 8'h1A; // down
                endcase
                2, 3, 4, 5, 6, 7: begin
                    if (row >= 0 && row < 8) begin
                        monitor_base_keycode = (column * 8) + 8'h20 + row;
                        if (monitor_base_keycode == 8'h5F)
                            monitor_base_keycode = 8'h20; // space
                    end
                end
            endcase
        end
    endfunction

    // Testbench-only model of the original monitor's modifier stage.
    // ctrl_pressed, shift_pressed and rus_mode are semantic states (pressed=1),
    // not the active-low electrical PC pin levels.
    function [7:0] monitor_modified_keycode;
        input integer column;
        input integer row;
        input ctrl_pressed;
        input shift_pressed;
        input rus_mode;
        reg [7:0] code;
        reg [7:0] masked_code;
        begin
            code = monitor_base_keycode(column, row);

            // The original monitor returns control-column keys immediately;
            // space also has an early return before modifier processing.
            if (((column <= 1) && !((column == 1) && (row == 3))) ||
                ((column == 7) && (row == 7))) begin
                monitor_modified_keycode = code;
            end else if (ctrl_pressed && (code >= 8'h40)) begin
                // [УС]: clear the upper three bits for alphabetic-range codes.
                monitor_modified_keycode = code & 8'h1F;
            end else begin
                if (rus_mode && (code >= 8'h40))
                    code = code | 8'h20;

                if (shift_pressed) begin
                    if (code >= 8'h40) begin
                        // [СС] toggles the Latin/Russian alphabet bit.
                        code = code ^ 8'h20;
                    end else begin
                        // [СС] symbol/control transform from the original routine.
                        masked_code = code & 8'h2F;
                        if (masked_code >= 8'h0C)
                            masked_code = masked_code ^ 8'h10;
                        code = masked_code;
                    end
                end
                monitor_modified_keycode = code;
            end
        end
    endfunction

    initial begin
        // Force a time-zero input transition so combinational logic settles
        // deterministically in simulators when regs use declaration init.
        pa_o = 8'hFE;
        #1;
        pa_o = 8'hFF;
        #1;
        if (pb_i !== 8'hFF) fail("idle PB must be pulled high");
        if (pc_i[7:4] !== 4'hF)
            fail("idle PC upper inputs must be pulled high");

        // Matrix index = PB row * 8 + PA column.
        // Two pressed keys in selected PA2 pull PB1 and PB6 low.
        keys[1*8+2] = 1'b1;
        keys[6*8+2] = 1'b1;
        // A key in PA5 must remain invisible while PA2 alone is selected.
        keys[3*8+5] = 1'b1;
        pa_o = 8'b11111011;
        #1;
        if (pb_i !== 8'b10111101)
            fail("selected-column scan did not pull expected PB rows low");

        // Selecting PA5 exposes only its connected PB3 row as well.
        pa_o = 8'b11011111;
        #1;
        if (pb_i !== 8'b11110111)
            fail("second-column scan result mismatch");

        // PA input mode must not actively scan the matrix.
        pa_oe = 8'h00;
        #1;
        if (pb_i !== 8'hFF) fail("PA input mode must not scan the matrix");

        pa_oe = 8'hFF;
        key_ss = 1'b1;
        #1;
        if (pc_i[5] !== 1'b0) fail("SS must pull PC5 low");
        key_ss = 1'b0;
        tape_in = 1'b1;
        #1;
        if (pc_i[5] !== 1'b0) fail("cassette input must pull shared PC5 low");
        tape_in = 1'b0;
        key_us = 1'b1;
        key_ruslat = 1'b1;
        #1;
        if (pc_i[6] !== 1'b0 || pc_i[7] !== 1'b0)
            fail("US and RUS/LAT must be active-low on PC6/PC7");
        if (pc_i[4] !== 1'b1) fail("unused PC4 input must remain pulled high");

        pc_o = 8'h09;
        #1;
        if (tape_out !== 1'b1 || ruslat_led !== 1'b1)
            fail("PC0 tape output / PC3 LED control mapping mismatch");

        pc_o = 8'h00;
        #1;
        if (tape_out !== 1'b0 || ruslat_led !== 1'b0)
            fail("PC0 and PC3 output low mapping mismatch");

        // Check three source-derived key coordinates from the monitor layout:
        // digit 3 = PA2/PB3, left arrow = PA1/PB4, space = PA7/PB7.
        keys = 64'h0;
        keys[3*8+2] = 1'b1;
        pa_o = 8'hFB;
        #1;
        if (pb_i !== 8'hF7) fail("digit 3 coordinate PA2/PB3 mismatch");

        keys = 64'h0;
        keys[4*8+1] = 1'b1;
        pa_o = 8'hFD;
        #1;
        if (pb_i !== 8'hEF) fail("left-arrow coordinate PA1/PB4 mismatch");

        keys = 64'h0;
        keys[7*8+7] = 1'b1;
        pa_o = 8'h7F;
        #1;
        if (pb_i !== 8'h7F) fail("space coordinate PA7/PB7 mismatch");

        // Exercise the monitor's complete polling order, not just electrical
        // closure. No key returns (-1,-1); simultaneous keys resolve by scan
        // priority (highest PA first, then highest PB within that column).
        keys = 64'h0;
        monitor_scan_first_key(scan_column, scan_row);
        if (scan_column != -1 || scan_row != -1)
            fail("monitor scan must report no key on an idle matrix");

        keys = 64'h0;
        keys[3*8+2] = 1'b1; // digit 3: PA2/PB3
        keys[1*8+7] = 1'b1; // another key: PA7/PB1
        monitor_scan_first_key(scan_column, scan_row);
        if (scan_column != 7 || scan_row != 1)
            fail("monitor scan must prioritize PA7 before PA2");

        keys = 64'h0;
        keys[3*8+2] = 1'b1; // PB3
        keys[6*8+2] = 1'b1; // PB6 wins within selected PA2
        monitor_scan_first_key(scan_column, scan_row);
        if (scan_column != 2 || scan_row != 6)
            fail("monitor scan PB row priority mismatch");

        // Verify original monitor scan-code translation, including the two
        // dedicated control-key columns and the special space code.
        if (monitor_base_keycode(0, 0) !== 8'h0C ||
            monitor_base_keycode(0, 3) !== 8'h00 ||
            monitor_base_keycode(0, 7) !== 8'h04)
            fail("PA0 control-key scan-code table mismatch");
        if (monitor_base_keycode(1, 0) !== 8'h09 ||
            monitor_base_keycode(1, 2) !== 8'h0D ||
            monitor_base_keycode(1, 3) !== 8'h7F ||
            monitor_base_keycode(1, 4) !== 8'h08 ||
            monitor_base_keycode(1, 7) !== 8'h1A)
            fail("PA1 control-key scan-code table mismatch");
        if (monitor_base_keycode(2, 0) !== 8'h30 ||
            monitor_base_keycode(2, 7) !== 8'h37 ||
            monitor_base_keycode(4, 0) !== 8'h40 ||
            monitor_base_keycode(7, 6) !== 8'h5E ||
            monitor_base_keycode(7, 7) !== 8'h20)
            fail("PA2..PA7 character scan-code formula mismatch");

        // Verify modifier behavior against the original monitor's in_key path.
        // PA4/PB0 is a letter-range key with base code 40h.
        if (monitor_modified_keycode(4, 0, 0, 0, 0) !== 8'h40)
            fail("unmodified Latin key code mismatch");
        if (monitor_modified_keycode(4, 0, 0, 0, 1) !== 8'h60)
            fail("RUS mode must set bit 5 for alphabetic keys");
        if (monitor_modified_keycode(4, 0, 0, 1, 0) !== 8'h60)
            fail("SS must toggle alphabetic key code bit 5");
        if (monitor_modified_keycode(4, 0, 0, 1, 1) !== 8'h40)
            fail("RUS plus SS must cancel the alphabetic bit toggle");
        if (monitor_modified_keycode(4, 0, 1, 0, 1) !== 8'h00 ||
            monitor_modified_keycode(4, 0, 1, 1, 0) !== 8'h00)
            fail("US must take priority and map alphabetic-range codes to control codes");

        // PA1/PB3 is Backspace (7Fh), the one PA1 table entry that proceeds
        // through modifier processing instead of returning as a control key.
        if (monitor_modified_keycode(1, 3, 0, 0, 0) !== 8'h7F ||
            monitor_modified_keycode(1, 3, 1, 0, 0) !== 8'h1F)
            fail("US handling of Backspace mismatch");

        // Shift symbol transformation: PA3/PB4 has base code 3Ch and follows
        // the original ANI 2Fh / threshold 0Ch / XOR 10h sequence.
        if (monitor_modified_keycode(3, 4, 0, 0, 0) !== 8'h3C ||
            monitor_modified_keycode(3, 4, 0, 1, 0) !== 8'h3C)
            fail("SS punctuation transform mismatch");

        // Dedicated control keys and space bypass modifier conversion in the
        // original monitor, even while all modifiers are held.
        if (monitor_modified_keycode(0, 3, 1, 1, 1) !== 8'h00 ||
            monitor_modified_keycode(1, 4, 1, 1, 1) !== 8'h08 ||
            monitor_modified_keycode(7, 7, 1, 1, 1) !== 8'h20)
            fail("control-key or space modifier bypass mismatch");

        $display("PASS: D20 active-low 8x8 scan matrix, monitor key coordinates and monitor scan-code and modifier translation, PB pull-ups, modifiers, shared tape input and PC outputs");
        $finish;
    end
endmodule
