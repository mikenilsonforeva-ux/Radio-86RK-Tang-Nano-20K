#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/cpu_smoke"
mkdir -p "$BUILD_DIR"

command -v iverilog >/dev/null || {
  echo "ERROR: iverilog is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}
command -v vvp >/dev/null || {
  echo "ERROR: vvp is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}

iverilog -g2012 -Wall -s tb_cpu_smoke \
  -o "$BUILD_DIR/tb_cpu_smoke.vvp" \
  "$ROOT/rtl/cpu8080/vm80_wb.v" \
  "$ROOT/rtl/cpu8080/radio86rk_cpu.v" \
  "$ROOT/simulation/cpu/tb_cpu_smoke.v"

timeout 30s vvp "$BUILD_DIR/tb_cpu_smoke.vvp"
