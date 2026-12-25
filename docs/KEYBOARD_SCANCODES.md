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

## Modifier processing is a separate stage

The original monitor applies [УС] (PC6), [СС] (PC5) and the RUS/LAT
state after obtaining the base scan code. Their effects depend on whether
the key is a letter, a symbol, a control key or space. The electrical matrix
RTL only exposes the modifier pin levels; it does not translate characters.

This repository's testbench models and checks the base coordinate-to-code
conversion. It does not claim to implement the monitor's complete modifier,
debounce, key-repeat or character-input routines.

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
