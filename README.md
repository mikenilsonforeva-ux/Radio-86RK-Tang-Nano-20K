# Radio-86RK for Sipeed Tang Nano 20K

FPGA recreation of the Soviet Radio-86RK home computer, targeting the Sipeed Tang Nano 20K (Gowin GW2AR-LV18).

## Project status

**Phase 2 — CPU, memory and address decode foundation.**

Implemented and passing directed Icarus Verilog tests:

- licensed Intel 8080-compatible CPU core and project bus wrapper;
- DMA-priority shared-bus arbiter;
- parameterized synchronous 16/32 KiB FPGA RAM;
- initial CPU/DMA shared low-memory fabric;
- original peripheral address-window decoder;
- 2 KiB monitor ROM model with reset-time low-address overlay;
- integrated CPU/ROM/RAM/DMA system bus and synthetic boot program starting with `JMP F803h`.

The original monitor ROM image is not included. Peripheral register models, exact КР580ВТ57 cycle-level behavior, full video/keyboard/cassette implementation, and Gowin synthesis/real-board validation remain in progress.

## Research documentation

- [History and origin](docs/HISTORY.md)
- [Original architecture](docs/ARCHITECTURE.md)
- [CPU core evaluation](docs/CPU_CORE_EVALUATION.md)
- [CPU validation results](docs/CPU_VALIDATION.md)
- [Third-party source attribution](docs/THIRD_PARTY.md)
- [Memory map and reset overlay](docs/MEMORY_MAP.md)
- [FPGA RAM implementation](docs/MEMORY_IMPLEMENTATION.md)
- [Original address decoder](docs/ADDRESS_DECODER.md)
- [Monitor ROM implementation and licensing](docs/ROM_IMPLEMENTATION.md)
- [CPU/DMA memory fabric](docs/MEMORY_FABRIC.md)
- [Integrated system bus and boot](docs/SYSTEM_BUS.md)
- [FPGA unified-bus arbitration](docs/BUS_ARBITRATION.md)
- [Original schematic provenance and reconstruction plan](docs/ORIGINAL_SCHEMATIC.md)
- [Schematic-to-FPGA cross-reference](docs/SCHEMATIC_CROSS_REFERENCE.md)
- [Detailed schematic reconstruction notes](docs/SCHEMATIC_NETLIST_NOTES.md)
- [Component and datasheet index](docs/COMPONENTS.md)
- [Tang Nano 20K board resources](docs/TANG_NANO_20K.md)
- [Research and source policy](docs/RESEARCH_METHOD.md)
- [Authored functional block diagram](hardware/original_radio86rk/block_diagram.svg)

## Repository map

- `docs/` — historical research, architecture, memory and I/O maps, timing notes.
- `hardware/` — board information, original schematic references and derived block diagrams.
- `rtl/` — CPU wrapper, bus arbiter, BRAM, memory fabric, address decoder and monitor ROM model.
- `rom/` — legally redistributable firmware and character-generator assets only.
- `simulation/` — CPU, bus, RAM, memory-fabric, decoder and ROM-overlay testbenches.
- `constraints/` — Tang Nano 20K pin and timing constraints.
- `gowin/` — Gowin project files.

## Simulation regression

The CPU regression (GitHub Actions run #17) passed in 286 simulated cycles. It checks arithmetic, selected condition flags and branches, DAA, conditional/unconditional CALL/RET, a Wishbone wait state, memory writes and persistent HLT status.

Dedicated workflows also pass for:
- DMA priority, request latching, wait states, ACK routing and CPU resumption;
- 16/32 KiB RAM boundaries, synchronous reads/writes and single-ACK behavior;
- CPU/DMA shared RAM transactions;
- original peripheral address windows and 16/32 KiB RAM decode;
- synthetic 2 KiB monitor ROM overlay and normal `F800h` mapping;
- end-to-end CPU boot, RAM write/read/compare and DMA readback.

Run all local tests from the repository root:

```bash
bash scripts/run_cpu_smoke.sh
bash scripts/run_bus_arbiter.sh
bash scripts/run_bram.sh
bash scripts/run_memory_fabric.sh
bash scripts/run_address_decoder.sh
bash scripts/run_monitor_rom_overlay.sh
bash scripts/run_system_boot.sh
```

All scripts require Icarus Verilog (`sudo apt install iverilog` on Ubuntu).

These are directed tests, not complete 8080 diagnostic certification or cycle-accurate proof of the original computer. Interrupts, exhaustive opcode/flag coverage, original DMA refresh timing, peripheral register behavior, analog video, and hardware timing remain unverified.

## Research discipline

Hardware facts are tied to sources and marked as **primary-source confirmed**, **cross-checked**, or **to be verified**. Emulator behavior and modern clones are not treated as proof of original hardware behavior. ROMs, scans and third-party RTL are included only when redistribution is permitted; otherwise provenance and retrieval instructions are documented.

## Target board

Sipeed Tang Nano 20K, Gowin GW2AR-LV18QN88C8/I7. Exact board revision, pin assignments and clock sources will be recorded after checking the matching official board documentation.

## License

Project licensing will be finalized after identifying the provenance and redistribution terms of every included source file and asset. See [docs/RESEARCH_METHOD.md](docs/RESEARCH_METHOD.md).
