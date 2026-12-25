# CPU/DMA memory fabric

## Current implementation

`rtl/memory/radio86rk_memory_fabric.v` connects three verified blocks:

- CPU transaction input;
- DMA transaction input;
- `radio86rk_bus_arbiter` with DMA priority;
- `radio86rk_bram` configured for 16 KiB or 32 KiB.

This is the initial low-memory fabric only. It is not yet the complete Radio-86RK address decoder.

## Transaction behavior

1. CPU and DMA can request access concurrently.
2. DMA wins arbitration when both requests are pending.
3. The arbiter captures the winning request.
4. The synchronous BRAM performs the transaction and returns a one-cycle ACK.
5. ACK/data are routed to the winning master only.
6. A waiting CPU request is serviced after DMA completes.

The fabric supports reads and writes from both masters. The current BRAM range is selected by `RAM_ADDR_WIDTH`: 16 KiB for 14 address bits or 32 KiB for 15 address bits.

## Verification

GitHub Actions workflow **Memory fabric test**, run #17, passed.

The test verifies:
- simultaneous CPU read and DMA write to the same address;
- DMA priority;
- CPU held without ACK while DMA is active;
- CPU reads the value written by DMA after the DMA transaction completes;
- CPU write/read round trip;
- DMA readback of CPU-written data.

Expected result:

```text
PASS: CPU/DMA shared BRAM writes, reads, DMA priority and CPU stall/resume
```

Run locally:

```bash
bash scripts/run_memory_fabric.sh
```

## Current boundary

The fabric only serves low RAM addresses. High-address requests do not yet receive a response. Monitor ROM, peripheral chip selects, RESET boot overlay, and the original КР580ВТ57/КР580ВГ75 DMA protocol are intentionally not emulated here.

The next integration step is a verified address decoder and ROM/boot overlay, followed by mapping the peripherals into the same address space.
