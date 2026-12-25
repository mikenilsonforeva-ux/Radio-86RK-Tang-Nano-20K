# Integrated Radio-86RK system bus

## Current RTL

`rtl/memory/radio86rk_system_bus.v` connects:
- the CPU's Wishbone-style bus request;
- the DMA master request;
- the DMA-priority bus arbiter;
- the parameterized 16/32 KiB synchronous RAM;
- the 2 KiB monitor ROM model;
- the original Radio-86RK address decoder.

The bus exports chip-select signals for the future КР580ВТ57, КР580ВГ75 and two КР580ИК55 models. Their register logic is not implemented yet; `peripheral_ack` and `peripheral_rdata` are the integration interface for those future blocks.

## Reset and boot flow

1. Reset activates the 2 KiB ROM overlay at `0000h–07FFh`.
2. The CPU fetches the synthetic reset vector `JMP F803h`.
3. After the three reset-vector steps (`C3 03 F8`), the CPU presents a valid request with A15 high and the overlay latch releases. The FPGA behavior is an abstraction of the D13.2/A15/DBIN circuit and still needs exact cycle-level comparison.
4. The monitor ROM is then selected at `F800h–FFFFh`.
5. The synthetic program initializes a RAM marker, writes `5Ah` to `1234h`, reads it back and compares it.
6. If the comparison fails, the program writes `EEh` to `1235h`; otherwise it reaches HLT.
7. The testbench reads both RAM bytes through the DMA master to verify the result independently.

The synthetic ROM is a project-authored test fixture. It is not the original Radio-86RK monitor firmware.

## Verification

GitHub Actions workflow **Integrated system boot test**, run #5, passed:

```text
PASS: CPU reset boot overlay, JMP F803h, ROM execution, RAM write/read/compare and DMA readback in 160 CPU cycles
```

This is the first end-to-end simulation of CPU + reset overlay + ROM + address decode + RAM + DMA arbitration.

Run locally:

```bash
bash scripts/run_system_boot.sh
```

## Limitations

This is not yet a complete computer implementation:
- no original monitor ROM image is bundled;
- PPI and VG75 register models are not connected;
- the DMA register window is decoded, but the original КР580ВТ57 protocol is not implemented;
- no keyboard matrix, cassette interface, character generator or video timing is connected;
- Gowin synthesis and Tang Nano 20K hardware execution have not yet been verified.
