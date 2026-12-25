# CPU validation

## Current local smoke-test result

The initial CPU smoke test was run on Ubuntu 24.04 with Icarus Verilog 12.0.

Observed result:

```text
PASS: CPU arithmetic, stack, conditional jump and memory writes completed in 104 cycles
```

The testbench exercises the 8080 core through the Radio-86RK unified-memory wrapper. It checks:

- `LXI SP` and immediate register loads;
- register arithmetic (`ADD B`);
- `PUSH PSW` / `POP PSW`;
- `STA addr` memory writes;
- `XRA A` and conditional `JZ`;
- correct skipping of an untaken code path;
- `HLT` after the final memory write.

This is a smoke test, not a complete 8080 instruction-set or cycle-accuracy certification.

## Run locally

Ubuntu:

```bash
sudo apt install iverilog
bash scripts/run_cpu_smoke.sh
```

Expected final line:

```text
PASS: CPU arithmetic, stack, conditional jump and memory writes completed in 104 cycles
```

The test creates generated files under `build/cpu_smoke/`; these are local build outputs and should not be committed.

## Simulation timescale

The CPU wrapper and the imported `vm80_wb` core explicitly declare:

```verilog
`timescale 1ns/1ps
```

This removes Icarus Verilog's warning about design elements without an explicit time unit/precision. The directive does not alter synthesizable logic or the intended hardware clock rate.

## Next verification milestones

1. Add independent tests for all documented 8080 instructions and flag behavior.
2. Add wait-state tests for the external bus acknowledge.
3. Verify interrupt enable/disable and interrupt acknowledge behavior.
4. Verify reset sequencing and halted-state behavior.
5. Run a known 8080 diagnostic suite before integrating the CPU into the complete Radio-86RK memory/peripheral system.
