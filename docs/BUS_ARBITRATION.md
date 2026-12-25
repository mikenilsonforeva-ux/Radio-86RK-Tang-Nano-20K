# FPGA unified-bus arbitration

## Scope

`rtl/bus/radio86rk_bus_arbiter.v` is an FPGA-side transaction arbiter. It is not a transistor-level or pin-compatible reproduction of the original КР580ВТ57/КР580ИК57 DMA controller.

The module separates the CPU's Wishbone-style request from a DMA request and routes one selected transaction to a shared memory/peripheral slave.

## Arbitration policy

- DMA has priority when both masters request the bus while the arbiter is idle.
- The selected master's address, direction and write data are captured at grant time.
- Ownership remains fixed until the slave asserts `slave_ack`.
- ACK is routed only to the selected master.
- The CPU receives no ACK while DMA owns the bus; the CPU core therefore remains stalled on its outstanding request.
- Once the DMA transaction completes, a still-pending CPU request is selected.

The current implementation is a single-transaction, non-pipelined arbiter. It assumes each master holds its request until its ACK and that a DMA requester deasserts `dma_req` after completion.

## Interface contract

CPU request:
- `cpu_cyc && cpu_stb`
- `cpu_we`, `cpu_addr[15:0]`, `cpu_wdata[7:0]`
- returned `cpu_rdata[7:0]` and `cpu_ack`

DMA request:
- `dma_req`
- `dma_we`, `dma_addr[15:0]`, `dma_wdata[7:0]`
- returned `dma_rdata[7:0]` and `dma_ack`

Shared slave:
- `slave_cyc`, `slave_stb`, `slave_we`, `slave_addr[15:0]`, `slave_wdata[7:0]`
- `slave_rdata[7:0]`, `slave_ack`

## Verification

GitHub Actions workflow **Bus arbiter test**, run #1, passed with Icarus Verilog 12.0.

The testbench verifies:
1. DMA wins when CPU and DMA request simultaneously.
2. Captured DMA address and write data remain stable during wait states.
3. CPU does not receive ACK while DMA owns the bus.
4. DMA ACK is routed only to DMA.
5. The pending CPU transaction is granted after DMA completion.
6. CPU address remains stable during its own wait state.
7. CPU ACK/data routing is correct.
8. The arbiter returns to IDLE after completion.

Expected test result:

```text
PASS: DMA priority, request latching, wait states, ACK routing and CPU resumption
```

## Important distinction from the original computer

The original Радио-86РК uses a dedicated DMA controller and a specific HOLD/HLDA/DACK/DRQ timing relationship with the CPU, DRAM and КР580ВГ75. This arbiter is only a clean FPGA transaction-level mechanism to serialize memory access. It does not yet implement the original controller's channel registers, refresh cycles, DRQ timing, DACK pulses, or the special IORD/MEMW/IOWR wiring.

Those behaviors remain a separate implementation and verification task. The arbiter must be integrated with a future DMA controller model only after the original signal timing has been reconstructed from the schematic and 1986 articles.
