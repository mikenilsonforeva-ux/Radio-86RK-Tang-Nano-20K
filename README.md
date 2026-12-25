# Radio-86RK for Sipeed Tang Nano 20K

An FPGA recreation of the Soviet Radio-86RK home computer, targeting the Sipeed Tang Nano 20K board.

## Project status

**Phase 0 — historical and hardware research.** No RTL implementation is considered validated yet.

## Goals

- Document the original Radio-86RK architecture and hardware using traceable primary sources.
- Preserve software-visible behavior and timing where practical.
- Implement the machine in synthesizable Verilog/SystemVerilog for the Gowin GW2AR-LV18 FPGA.
- Validate each subsystem with simulation before board integration.
- Maintain a reproducible local Git checkout and public project history.

## Repository map

- `docs/` — historical research, architecture, memory and I/O maps, timing notes.
- `hardware/` — board information, original schematics and derived block diagrams.
- `rtl/` — synthesizable hardware description.
- `rom/` — legally redistributable firmware and character-generator assets, with provenance.
- `simulation/` — testbenches and reference tests.
- `constraints/` — Tang Nano 20K pin and timing constraints.
- `gowin/` — Gowin project files.

## Research discipline

All hardware facts must be tied to a source and marked as one of: **primary-source confirmed**, **cross-checked**, or **to be verified**. Do not treat emulator behavior or a modern clone as proof of original hardware behavior. ROMs, scans and third-party RTL must only be included when redistribution terms permit it; otherwise document provenance and provide retrieval instructions.

## Target board

Sipeed Tang Nano 20K, Gowin GW2AR-LV18 FPGA. The exact board revision, pin assignments and clock sources will be recorded after checking the official board documentation.

## License

Project licensing will be finalized after identifying the provenance and redistribution terms of every included source file and asset. See `docs/RESEARCH_METHOD.md`.