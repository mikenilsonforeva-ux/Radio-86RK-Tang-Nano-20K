# Radio-86RK address decoder

## Implemented address windows

`rtl/memory/radio86rk_address_decoder.v` implements the first FPGA version of the original D11-style high-address decode.

| A15:A13 | Address window | FPGA select |
|---|---|---|
| `100` | `8000h–9FFFh` | Keyboard PPI D20 |
| `101` | `A000h–BFFFh` | External PPI D14 |
| `110` | `C000h–DFFFh` | Display controller D8 |
| `111` | `E000h–FFFFh` | DMA D2 on writes; monitor ROM D17 on reads |

The top window is shared by D2 and D17: the DMA controller is write-selected, while the monitor ROM is read-selected. The physical 2 KiB ROM is mapped at `F800h–FFFFh`; its low 11 address bits select the ROM byte.

The 16 KiB RAM configuration accepts `0000h–3FFFh`; the 32 KiB configuration accepts `0000h–7FFFh`.

## Reset-time overlay

After reset, the decoder temporarily maps the monitor ROM into `0000h–07FFh`. The synthetic startup image contains `JMP F803h`. When the CPU subsequently presents a valid bus request with A15 high, the overlay latch is released. The ROM then responds at its normal `F800h–FFFFh` window.

The RTL implements this as a synchronous FPGA abstraction of the D13.2/A15 startup circuit. Exact electrical edge timing and any gating visible in the original schematic remain subject to a later cycle-level comparison.

## Source cross-check

The original 1988 adjustment article provides a diagnostic program with:
- `VG75 EQU 0C000H`; the test writes controller initialization data at `VG75+1`;
- `VT57 EQU 0E000H`; DMA controller control writes use `VT57+8`;
- `VV55 EQU 8000H`; the keyboard PPI control word is written at `VV55+3`;
- `ORG 0F800H` for the monitor program.

The article's step-by-step reset procedure confirms the reset ROM byte `C3h`, operands `01Bh` and `0F8h`, then the D13.2 startup latch changes state after the three reset-vector steps. The FPGA implementation approximates this with a CPU request carrying A15=1; it is functionally tested but still needs cycle-level matching against the original D13.2/DBIN logic.

The book's figure 2.3 and accompanying text describe A13–A15 decode windows and the 16/32 KiB RAM layouts.

Sources:
- D. Gorshkov, G. Zelenko, Yu. Ozerov, «Ещё раз о наладке», Радио, 1988 №7: https://emuverse.ru/wiki/Радио-86РК/Радио_07-88/Еще_раз_о_наладке
- G. Zelenko, V. Panov, S. Popov, «Домашний компьютер», 1989, figures 2.2–2.4: https://www.computer-museum.ru/books/radio/mrb1139.pdf

## Verification

GitHub Actions workflow **Address decoder test**, run #15, passed:
- all four peripheral windows;
- shared D2/D17 top window and read/write distinction;
- 16/32 KiB RAM boundaries;
- low reset overlay overrides the low RAM window, RAM is restored after overlay release, and normal `F800h` ROM mapping;
- overlay re-arming on reset.

Expected result:

```text
PASS: peripheral windows, 16K/32K RAM decode, ROM window and reset overlay
```

Run locally:

```bash
bash scripts/run_address_decoder.sh
```
