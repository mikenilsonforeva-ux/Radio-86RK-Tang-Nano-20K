# Monitor ROM implementation and licensing

## RTL model

`rtl/memory/radio86rk_monitor_rom.v` models the physical 2 KiB monitor ROM as a synchronous read-only memory with a one-transaction ACK handshake.

The module accepts an `INIT_FILE` parameter. Supply a hex file containing the 2048 ROM bytes, one byte per line, in the format accepted by Verilog `$readmemh`.

Example integration parameter:

```verilog
.INIT_FILE("rom/monitor/monitor.hex")
```

No original Radio-86RK monitor dump is included in this repository. The original firmware is treated as a separately sourced copyrighted asset; only add a dump if its redistribution terms or explicit permission allow it. A user-provided local image can be used without committing it to the public repository.

## Reset overlay

The address decoder maps the same 2 KiB ROM image temporarily at `0000h–07FFh` after reset. The original startup code begins with `JMP F803h`; after the CPU presents an address with A15 high, the overlay is released and the monitor is read from `F800h–FFFFh`.

## Synthetic test image

`simulation/memory/boot_test_rom.hex` is a tiny, original test fixture, not a copy of the Radio-86RK monitor. It contains a project-authored test program:
- offset 0: `C3 03 F8` — `JMP F803h`;
- at `F803h`: initialize RAM marker `1235h`, write/read/compare `5Ah` at `1234h`;
- success path: `HLT` at `F815h`;
- failure path: write `EEh` to `1235h`, then `HLT` at `F81Eh`.

It is used to verify reset overlay, address translation, normal ROM mapping and an end-to-end CPU/RAM boot test.

## Verification

GitHub Actions workflow **Monitor ROM overlay test**, run #12, passed.

Expected result:

```text
PASS: synthetic 2K monitor ROM, low reset overlay, jump to F803h, diagnostic bytes and normal ROM mapping
```

Run locally:

```bash
bash scripts/run_monitor_rom_overlay.sh
```

The test proves the synthetic boot path through the RTL model. It does not prove that the original monitor image is present or that every original monitor revision is compatible.
