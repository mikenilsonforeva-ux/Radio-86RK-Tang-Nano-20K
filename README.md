# Radio-86RK for Sipeed Tang Nano 20K

An FPGA recreation of the Soviet Radio-86RK home computer, targeting the Sipeed Tang Nano 20K board.

## Project status

**Phase 2 — CPU and low-memory fabric.** A licensed 8080 core, unified-bus wrapper, DMA-priority transaction arbiter, parameterized 16/32 KiB synchronous RAM and an initial CPU/DMA memory fabric are implemented. Directed Icarus Verilog tests pass. Peripheral decode, 16/32 KiB RAM boundaries, monitor ROM reset overlay and a synthetic boot path are now covered by directed tests. Original DMA controller timing, peripheral register models, original monitor image integration and Gowin synthesis remain in progress.

## Goals

- Document the original Radio-86RK architecture and hardware using traceable primary sources.
- Preserve software-visible behavior and timing where practical.
- Implement the machine in synthesizable Verilog/SystemVerilog for the Gowin GW2AR-LV18 FPGA.
- Validate each subsystem with simulation before board integration.
- Maintain a reproducible local Git checkout and public project history.

## Research documentation

- [History and origin](docs/HISTORY.md)
- [Original architecture](docs/ARCHITECTURE.md)
- [CPU core evaluation](docs/CPU_CORE_EVALUATION.md)
- [Third-party source attribution](docs/THIRD_PARTY.md)
- [Memory map and reset overlay](docs/MEMORY_MAP.md)
- [FPGA RAM implementation](docs/MEMORY_IMPLEMENTATION.md)
- [Original address decoder](docs/ADDRESS_DECODER.md)
- [Monitor ROM implementation and licensing](docs/ROM_IMPLEMENTATION.md)
- [CPU/DMA memory fabric](docs/MEMORY_FABRIC.md)
- [FPGA unified-bus arbitration](docs/BUS_ARBITRATION.md)
- [FPGA RAM implementation](docs/MEMORY_IMPLEMENTATION.md)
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
- `rtl/` — synthesizable hardware description (8080 wrapper, bus arbiter, BRAM, memory fabric, address decoder and monitor ROM model).
- `rom/` — legally redistributable firmware and character-generator assets, with provenance.
- `simulation/` — CPU, bus-arbiter, BRAM, memory-fabric, address-decoder and ROM-overlay testbenches.
- `constraints/` — Tang Nano 20K pin and timing constraints.
- `gowin/` — Gowin project files.

## Simulation regression

A third-party 8080 Wishbone core has been vendored with its CC-BY 3.0 attribution. A project-specific unified-memory-bus wrapper and a minimal CPU smoke test are present. The initial GitHub Actions run passed: the core executed MVI/STA/HLT and wrote 0x42 to address 0x2000 in 21 simulated cycles. The current directed regression also checks arithmetic flags and conditional branches, DAA, conditional/unconditional CALL/RET, a Wishbone wait state with stable bus signals, memory writes and persistent HLT status (run #17 passed in 286 simulated cycles). This is not a full 8080 diagnostic suite; exhaustive instruction coverage, interrupt behavior, DMA arbitration, reset timing and Gowin synthesis remain unverified. After cloning, run `bash scripts/run_cpu_smoke.sh`, `bash scripts/run_bus_arbiter.sh` and `bash scripts/run_bram.sh` (both require Icarus Verilog).

## Research discipline

All hardware facts must be tied to a source and marked as one of: **primary-source confirmed**, **cross-checked**, or **to be verified**. Do not treat emulator behavior or a modern clone as proof of original hardware behavior. ROMs, scans and third-party RTL must only be included when their license or permission clearly allows redistribution; otherwise document provenance and provide retrieval instructions.

## Target board

Sipeed Tang Nano 20K, Gowin GW2AR-LV18QN88C8/I7. The exact board revision, pin assignments and clock sources will be recorded after checking the matching official board documentation.

## License

Project licensing will be finalized after identifying the provenance and redistribution terms of every included source file and asset. See [docs/RESEARCH_METHOD.md](docs/RESEARCH_METHOD.md).
