# D20 physical keyboard layout

This document maps logical D20 matrix coordinates to the original Radio-86RK key legends. It is a key legend map, not a connector pinout.

## Coordinate convention

- PA0..PA7 are the eight scan columns.
- PB0..PB7 are the eight sensed rows.
- A key at column PAx and row PBy is represented by matrix_keys_i[8*y + x] = 1.
- A pressed key pulls the selected PB row low only while its PA scan line is selected low.
- The three independent modifier keys are not part of this 8x8 matrix.

The original monitor initializes D20 with control word 8Ah and scans PA columns in this order: PA7, PA6, PA5, PA4, PA3, PA2, PA1, PA0. It writes one active-low scan pattern to port A, reads port B, and identifies the active PB row. The table below is written in ascending PA/PB bit order for clarity; it is not the temporal scan order.

## Key legend matrix

| PB row / PA column | PA0 | PA1 | PA2 | PA3 | PA4 | PA5 | PA6 | PA7 |
|---|---|---|---|---|---|---|---|---|
| PB0 | Home / ↖ | Tab | 0 | 8 | Ю | Х | П | Ь |
| PB1 | СТР | ПС | 1 | 9 | А | И | Я | Ы |
| PB2 | АР2 | ВК | 2 | : | Б | Й | Р | З |
| PB3 | F1 | ЗБ | 3 | ; | Ц | К | С | Ш |
| PB4 | F2 | ← | 4 | , | Д | Л | Т | Э |
| PB5 | F3 | ↑ | 5 | - | Е | М | У | Щ |
| PB6 | F4 | → | 6 | . | Ф | Н | Ж | Ч |
| PB7 | F5 (not fitted in basic keyboard) | ↓ | 7 | / | Г | О | В | Space |

The monitor ROM has a compatibility entry for F5 in the PA0/PB7 position, but the standard minimal keyboard does not necessarily populate that key.

## Monitor-ROM scan sequence

The original monitor scan loop starts with a one-bit value in L, rotates it right, complements it, and writes the result to 8000h. The resulting PA values are:

| Scan pass | Port A value | Selected line |
|---:|---:|---|
| 1 | 7Fh | PA7 |
| 2 | BFh | PA6 |
| 3 | DFh | PA5 |
| 4 | EFh | PA4 |
| 5 | F7h | PA3 |
| 6 | FBh | PA2 |
| 7 | FDh | PA1 |
| 8 | FEh | PA0 |

For a selected column, the monitor reads 8001h. Idle PB is FFh. The pressed row appears as a zero bit. Monitor software performs debounce, key selection, character conversion, modifier handling and repeat; these are not implemented by the electrical matrix module.

## RTL coordinate examples

- PA2 + PB3 (digit 3): vector bit matrix_keys_i[26].
- PA1 + PB4 (left arrow): vector bit matrix_keys_i[33].
- PA7 + PB7 (space): vector bit matrix_keys_i[63].

For PA2 selected low (FBh) and PA2/PB3 pressed, PB reads F7h.

## Sources

1. Original Radio magazine article, keyboard section: describes PA as active-low sequential scan outputs, PB as pulled-up inputs, and PC5..PC7 as modifier inputs. See the 1986 article, issue 6, pages 26 onward: https://djvu.online/file/GzCxallDFJh6s
2. Disassembled original monitor ROM, labels and scan routine FE72..FF: https://rk86.ru/monitor/
3. Secondary matrix transcription used as a cross-check: https://emuverse.ru/wiki/Радио-86РК/Радио_04-07-86/Клавиатура