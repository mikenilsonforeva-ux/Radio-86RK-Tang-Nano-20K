# CPU validation

## Current CI smoke-test result

The test was run by GitHub Actions with Icarus Verilog 12.0.

Observed result (workflow run #17):

```text
PASS: CPU arithmetic, stack, Z-branch, wait-state bus stability, carry/zero/parity/sign flags, DAA, memory writes and conditional/unconditional CALL/RET, persistent HLT status confirmed in 286 cycles
```

The testbench exercises the 8080 core through the Radio-86RK unified-memory wrapper. It checks:

- `LXI SP` and immediate register loads;
- register arithmetic (`ADD B`);
- `PUSH PSW` / `POP PSW`;
- `STA addr` memory writes;
- `XRA A` and conditional `JZ`;
- carry flag and conditional `JC` after `FFh + 01h`;
- zero flag and conditional `JZ`;
- even parity and conditional `JPE`;
- sign flag and conditional `JM`;
- decimal adjust (`DAA`), with `FFh + 01h` producing `66h`;
- conditional CALL (`CZ`) and unconditional CALL/RET through a subroutine;
- correct skipping of all untaken failure paths;
- an externally inserted wait state on the first bus request;
- stability of address, direction and write data while ACK is withheld;
- assertion and persistence of the core's HLT status tag.

The test checks the results in memory:
- `2000h = 46h` (register addition and PUSH/POP PSW path);
- `2001h = 5Ah` (normal path reaches the final program section);
- `2002h..2006h = 00h` (conditional branches skipped their failure markers);
- `2007h = 66h` (DAA result);
- `2008h = 77h` (subroutine reached by conditional and unconditional CALL).

The bus test deliberately does not require the bus to become idle after HLT. The imported core's external bus behavior in the halted state must be characterized from its implementation and/or upstream documentation rather than assumed by the testbench.

This is still a directed smoke test, not a complete 8080 instruction-set, interrupt, or cycle-accuracy certification. In particular, it does not yet test every flag transition or every conditional opcode.

## Run locally

Ubuntu:

```bash
sudo apt install iverilog
bash scripts/run_cpu_smoke.sh
```

Expected final line:

```text
PASS: CPU arithmetic, stack, Z-branch, wait-state bus stability, carry/zero/parity/sign flags, DAA, memory writes and conditional/unconditional CALL/RET, persistent HLT status confirmed in 286 cycles
```

The test creates generated files under `build/cpu_smoke/`; these are local build outputs and should not be committed.

## Simulation timescale

The CPU wrapper and the imported `vm80_wb` core explicitly declare:

```verilog
`timescale 1ns/1ps
```

The directive was added to the upstream core file as a simulation-only source change. It does not alter synthesizable logic or the intended hardware clock rate. It removes Icarus Verilog's warning about design elements without an explicit time unit/precision.

## Next verification milestones

1. Test subtraction, borrow, auxiliary carry, compare and logical operations.
2. Add coverage for CALL/RET, conditional calls/returns, RST and all register-pair operations.
3. Verify interrupt enable/disable and interrupt acknowledge behavior.
4. Verify reset sequencing and clock-enable stalls.
5. Run a known 8080 diagnostic suite before integrating the CPU into the complete Radio-86RK memory/peripheral system.
