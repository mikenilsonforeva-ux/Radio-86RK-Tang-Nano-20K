# FPGA RAM implementation

## Current RTL block

`rtl/memory/radio86rk_bram.v` implements a synchronous, single-port inferred FPGA RAM with a Wishbone-like request/ACK handshake.

The parameter selects the physical RAM capacity:

| `ADDR_WIDTH` | Capacity | Accepted address range |
|---:|---:|---|
| 14 | 16 KiB | `0000h–3FFFh` |
| 15 | 32 KiB | `0000h–7FFFh` |

The upper address bits are checked inside the module. An out-of-range request is not acknowledged and cannot alias onto the low part of RAM.

The RAM does not clear its contents on reset. This is intentional: inferred FPGA block RAM should not require a large reset loop, and the original computer's power-on RAM contents are not guaranteed to be zero.

## Bus handshake

1. In IDLE, the module accepts a selected `CYC/STB` request within its configured address range.
2. A write updates the addressed byte; a read captures the byte into the synchronous read-data register.
3. In RESP, the module asserts ACK for one clock.
4. In WAIT_DROP, it waits for the master to deassert `CYC/STB` before accepting another request.

The WAIT_DROP state prevents a held request from being accepted repeatedly after the ACK edge. This is important when the RAM is connected behind the bus arbiter.

## Verification

GitHub Actions workflow **BRAM test**, run #19, passed.

It instantiates both 16 KiB and 32 KiB configurations and checks:
- read/write at address `0000h`;
- read/write at the last valid address (`3FFFh` or `7FFFh`);
- rejection of `4000h` by the 16 KiB instance;
- rejection of `8000h` by the 32 KiB instance;
- synchronous read data and a single ACK per held request.

Expected result:

```text
PASS: 16K/32K RAM boundaries, synchronous reads/writes and single-ACK handshake
```

Run locally:

```bash
bash scripts/run_bram.sh
```

## Not implemented yet

This block is only the RAM primitive. It is not yet the complete Radio-86RK memory subsystem. The following still need independent reconstruction and verification:

- exact address decoding for D11 and peripheral chip selects;
- the monitor ROM's physical 2 KiB mapping inside its decoded window;
- the RESET-time boot overlay and its release condition;
- 16 KiB/32 KiB configuration selection at system level;
- memory/peripheral read/write routing;
- integration with CPU and DMA arbitration;
- the display RAM address and monitor workspace placement in both configurations.

Do not infer the original boot overlay or peripheral addresses from this RAM test. Those details must be derived from the schematic and the original memory-map figure.
