# D20 keyboard scan codes

This document records the key codes returned by the original Radio-86RK
monitor after it has detected a pressed matrix coordinate. These are monitor
input codes, not ASCII for every key and not physical connector pin numbers.

## Coordinate-to-code rules

The matrix coordinate convention is defined in [KEYBOARD_LAYOUT.md](KEYBOARD_LAYOUT.md):
PAx is the column and PBy is the row.

### PA0: dedicated control-key table

| PB row | Key | Monitor code |
|---:|---|---:|
| 0 | Home / ↖ | 0Ch |
| 1 | СТР | 1Fh |
| 2 | АР2 | 1Bh |
| 3 | F1 | 00h |
| 4 | F2 | 01h |
| 5 | F3 | 02h |
| 6 | F4 | 03h |
| 7 | F5 (not fitted on basic keyboard) | 04h |

### PA1: dedicated control-key table

| PB row | Key | Monitor code |
|---:|---|---:|
| 0 | TAB | 09h |
| 1 | ПС | 0Ah |
| 2 | ВК | 0Dh |
| 3 | ЗБ | 7Fh |
| 4 | Left | 08h |
| 5 | Up | 19h |
| 6 | Right | 18h |
| 7 | Down | 1Ah |

### PA2 through PA7: character-key formula

For columns PA2..PA7, the original monitor calculates:

`code = (PA\ column \times 8) + 20h + PB\ row`

The exception is PA7/PB7 (space), which returns 20h instead of 5Fh.

Examples:
- PA2/PB0..PB7: 30h..37h (digits 0..7).
- PA3/PB0..PB7: 38h..3Fh (8, 9 and punctuation).
- PA4/PB0..PB7: 40h..47h.
- PA5/PB0..PB7: 48h..4Fh.
- PA6/PB0..PB7: 50h..57h.
- PA7/PB0..PB6: 58h..5Eh; PA7/PB7: 20h (space).

## Modifier processing (original 32 KiB monitor)

The original `in_key` routine applies modifier state after obtaining a base
scan code. The hardware contacts are active-low: [СС] is PC5, [УС] is PC6,
and [РУС/ЛАТ] is PC7. The monitor stores the persistent layout state in
`kbd_rus`; its `kbd_state` routine toggles that state after the RUS/LAT key
has passed the debounce/hold path and is released. The translation model
therefore accepts the current `rus_mode` state as an input; it does not
simulate the debounce or the physical key's press/release timing.

The source-derived translation order is:

1. PA0 control keys and PA1 control keys return directly, without modifier
   conversion. PA1/PB3 (ЗБ / Backspace, code 7Fh) is the exception and proceeds
   through the modifier path. Space (PA7/PB7, code 20h) also returns early.
2. If [УС] is pressed and the code is at least 40h, the monitor returns
   `code & 1Fh`. This takes priority over RUS and [СС].
3. Otherwise, when the stored RUS mode is active, codes at or above 40h have
   bit 5 set (`code | 20h`).
4. If [СС] is pressed, codes at or above 40h have bit 5 toggled
   (`code ^ 20h`). For lower codes the original routine applies
   `code & 2Fh`, then toggles bit 4 when that masked value is at least 0Ch.

For the ordinary PA2..PA7 letter range, RUS mode and [СС] therefore act as
opposite bit-5 transformations; pressing both cancels the transformation.
[УС] converts the alphabetic range to 00h..1Fh control codes. Backspace is
also affected because its 7Fh code enters this path. The special control-key
tables and space bypass it.

The electrical matrix RTL only exposes modifier pin levels; it does not
translate characters. The testbench includes a reference function for the
base mapping and the modifier stage, but not the complete monitor debounce,
key-repeat, RUS/LAT key timing, or input-buffer routines.

## Verification

`simulation/keyboard/tb_keyboard_matrix.v` checks representative entries
from both control-key tables, the character-code formula, and the special
space mapping. The scan order and simultaneous-key priority are checked
separately in the same testbench.

## Source

The mapping is transcribed from the disassembled original monitor's
`entry_scan_kbd` routine and tables at FE72h..FF2Ah:
https://rk86.ru/monitor/

A source-code implementation of the original 32 KiB monitor is also available:
https://github.com/radio-86rk/MONITOR
