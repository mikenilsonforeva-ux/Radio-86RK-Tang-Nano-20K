# Keyboard matrix model

`rtl/keyboard/radio86rk_keyboard_matrix.v` models the electrical behavior of the original normally-open 8×8 key matrix, not the software key-code translation.

- `pressed_keys[row*8 + column]` is asserted for a physically pressed key.
- Port A of PPI D20 supplies eight active-low row scan lines.
- Port B returns eight column bits with pull-up defaults (all ones).
- A pressed key pulls its Port B column low only while its Port A row is selected low.
- The diode-isolated matrix naturally supports the original scan pattern without allowing ordinary multi-key combinations to short scan rows together.

The matrix model is intentionally independent from the PPI core. Connect `keyboard_port_a_out` from the D20 instance to `scan_rows_n`, and `columns_n` back to `keyboard_port_b_in` in the future keyboard/peripheral top-level.

This module does not yet translate matrix coordinates into the Radio-86RK character codes, debounce switches, handle СС/УС/РУС-ЛАТ modifiers, or implement auto-repeat. The original article assigns those tasks to monitor software. The precise physical key-to-row/column wiring should be transcribed from the published keyboard figure before adding a fixed key layout.

## Verification

Run:

```bash
bash scripts/run_keyboard_matrix.sh
```

The test checks idle pull-ups, individual row scans, multiple keys on one row, inactive scan behavior, and simultaneous row selection.

## Source

D. Gorshkov, G. Zelenko, Yu. Ozerov, «Персональный радиолюбительский компьютер “Радио-86РК”», журнал «Радио», 1986 №5, keyboard circuit and scan description: https://djvu.online/file/GzCxallDFJh6s
