#!/usr/bin/env bash
set -euo pipefail

# Includes standalone PPI checks and D20 integration through the system bus.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

tests=(
  scripts/run_cpu_smoke.sh
  scripts/run_bus_arbiter.sh
  scripts/run_bram.sh
  scripts/run_memory_fabric.sh
  scripts/run_address_decoder.sh
  scripts/run_monitor_rom_overlay.sh
  scripts/run_system_boot.sh
  scripts/run_ppi8255.sh
  scripts/run_ppi_system_bus.sh
  scripts/run_keyboard_matrix.sh
)

for test_script in "${tests[@]}"; do
  echo
  echo "===== $test_script ====="
  bash "$test_script"
done

echo
echo "ALL RADIO-86RK DIRECTED SIMULATION TESTS PASSED"
