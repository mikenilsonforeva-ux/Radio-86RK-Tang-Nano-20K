# D20 keyboard matrix and cassette signals

## Source-backed electrical behavior

The D20 keyboard interface is based on the original Radio magazine article
"Персональный радиолюбительский компьютер «Радио-86РК»", issues 4–7/1986,
keyboard section (published in issue 6), and the monitor ROM listing.

Confirmed behavior from the article:

- PA is configured as Mode 0 output and generates an active-low scan pulse.
  Exactly one PA line is driven low while the other seven remain high.
- PB is configured as input. R8–R15 pull PB0–PB7 high when no key is pressed.
- A closed matrix contact transfers the selected low PA level to its PB row
  through the keyboard diode network.
- The monitor samples PB after selecting a PA line. Debouncing and key-repeat
  are software responsibilities, not part of the electrical matrix.
- Three modifier contacts use PC5–PC7 as active-low inputs.
- PC0 is connected to cassette output. PC5 is also shared with cassette input.
- PC3 drives the RUS/LAT indicator through inverter D9.6.
- PC1 and PC2 are free output lines in the standard monitor configuration.

The monitor initializes D20 with control word 8Ah:
PA output, PB input, PC0–PC3 output, PC4–PC7 input.

## RTL interface

The module rtl/keyboard/radio86rk_keyboard_matrix.v models the electrical
switch matrix. matrix_keys_i[PB_row * 8 + PA_column] represents a closed
normally-open contact. For each PB row, any closed key whose PA column is
currently driven low pulls that PB bit low. Otherwise PB remains high.

The electrical RTL module does not decode key legends or generate character
codes. Those functions remain in the monitor/software layer. A separate
testbench reference model verifies the original monitor's base scan-code mapping.

Port C mapping used by the model:

| Signal | Direction in monitor | Meaning |
|---|---|---|
| PC0 | output | Cassette output |
| PC1 | output | Free output |
| PC2 | output | Free output |
| PC3 | output | RUS/LAT LED control via D9.6 inverter |
| PC4 | input | Pulled-up, no keyboard function assigned |
| PC5 | input | SS modifier / cassette input shared line |
| PC6 | input | US modifier |
| PC7 | input | RUS/LAT modifier |

Modifier inputs in RTL are expressed as active-high semantic switch states;
the corresponding PC pin levels are active-low. tape_input_active_i is also
active-high and is ORed with the SS contact before active-low conversion on PC5.

## System-bus integration

The model is instantiated in radio86rk_system_bus and may be enabled with
keyboard_matrix_enable_i. When enabled, it receives the D20 PA output latch
and output-enable signals, and supplies PB/PC input levels to the PPI. The
64-bit switch vector and three modifier inputs are provided at the system-bus
boundary. The cassette-input semantic signal is supplied separately because
it shares PC5 with the SS modifier contact. PC0 and PC3 output functions are
exposed as keyboard_tape_output_o and keyboard_ruslat_led_drive_o.

When keyboard_matrix_enable_i is low, the existing external PB/PC input pins
remain the source, preserving the standalone PPI/system-bus test interface.

The system-bus integration test programs the monitor's 8Ah mode word,
selects PA2, closes a PB3/PA2 contact, reads F7h from PB, verifies the released
matrix reads FFh, checks active-low PC5/PC6/PC7 modifiers and shared tape input,
and verifies PC0/PC3 output signals.

## Matrix coordinates

The RTL uses a neutral electrical coordinate system: PB selects the row and
PA selects the column. The source-derived key legend map and the original
monitor's scan order are documented in [KEYBOARD_LAYOUT.md](KEYBOARD_LAYOUT.md).
The monitor's coordinate-to-code tables, character-key formula and special
space code are documented in [KEYBOARD_SCANCODES.md](KEYBOARD_SCANCODES.md).
The standalone matrix test checks representative coordinates for digit 3
(PA2/PB3), left arrow (PA1/PB4), and space (PA7/PB7).

It also runs a testbench-only polling model matching the monitor's scan order:
PA7 down to PA0, then PB7 down to PB0 for the first active row. It verifies
idle detection and simultaneous-key priority (first selected PA column, then
first active PB row). The same testbench checks both dedicated control-key
scan-code tables, the PA2..PA7 character-code formula and the special space code. This is a verification model, not additional hardware:
the real monitor performs this polling through the PPI.

The key legend map does not claim a physical connector pin numbering. A
particular keyboard PCB and its wiring should be checked before assigning
external connector pins.

## Validation

Run:

    bash scripts/run_keyboard_matrix.sh

The directed test covers idle pull-ups, active-low scan, two simultaneous
keys in one selected column, isolation of an unselected column, PA direction,
active-low modifiers, shared cassette input, and PC0/PC3 outputs.

## Sources

- D. Gorshkov, G. Zelenko, Yu. Ozerov, S. Popov, "Персональный радиолюбительский
  компьютер «Радио-86РК»", журнал «Радио», 1986, № 4–7, keyboard section.
  https://djvu.online/file/GzCxallDFJh6s
- Keyboard article transcription:
  https://emuverse.ru/wiki/Радио-86РК/Радио_04-07-86/Клавиатура
- Original monitor ROM register map and scan routine:
  https://rk86.ru/monitor/
- Secondary physical key-layout reconstruction (cross-check only):
  https://radio86rk.pbworks.com/w/page/60364529/
