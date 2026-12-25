# CPU validation

## Current CI smoke-test result

The test was run by GitHub Actions with Icarus Verilog 12.0.

Observed result:

```text
PASS: CPU arithmetic, stack, Z-branch, wait-state bus stability, memory writes and persistent HLT status confirmed in 106 cycles
```

The testbench exercises the 8080 core through the Radio-86RK unified-memory wrapper. It checks:

- `LXI SP` and immediate register loads;
- register arithmetic (`ADD B`);
- `PUSH PSW` / `POP PSW`;
- `STA addr` memory writes;
- `XRA A` and conditional `JZ`;
- correct skipping of an untaken code path;
- an externally inserted wait state on the first bus request;
- stability of address, direction and write data while ACK is withheld;
- assertion and persistence of the core's HLT status tag.

The bus test deliberately does not require the bus to become idle after HLT. The imported core's external bus behavior in the halted state must be characterized from its implementation and/or upstream documentation rather than assumed by the testbench.

This is a smoke test, not a complete 8080 instruction-set, interrupt, or cycle-accuracy certification.

## Run locally

Ubuntu:

```bash
sudo apt install iverilog
bash scripts/run_cpu_smoke.sh
```

Expected final line:

```text
PASS: CPU arithmetic, stack, Z-branch, wait-state bus stability, memory writes and persistent HLT status confirmed in 106 cycles
```

The test creates generated files under `build/cpu_smoke/`; these are local build outputs and should not be committed.

## Simulation timescale

The CPU wrapper and the imported `vm80_wb` core explicitly declare:

```verilog
`timescale 1ns/1ps
```

The directive was added to the upstream core file as a simulation-only source change. It does not alter synthesizable logic or the intended hardware clock rate. It removes Icarus Verilog's warning about design elements without an explicit time unit/precision.

## Next verification milestones

1. Add independent tests for 8080 arithmetic flags (CY, AC, Z, S, P).
2. Add coverage for CALL/RET, conditional calls/returns, RST and all register-pair operations.
3. Verify interrupt enable/disable and interrupt acknowledge behavior.
4. Verify reset sequencing and clock-enable stalls.
5. Run a known 8080 diagnostic suite before integrating the CPU into the complete Radio-86RK memory/peripheral system.
