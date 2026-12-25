#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/system_boot"
mkdir -p "$BUILD_DIR"

command -v iverilog >/dev/null || {
  echo "ERROR: iverilog is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}
command -v vvp >/dev/null || {
  echo "ERROR: vvp is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}

cd "$ROOT"
iverilog -g2012 -Wall -s tb_system_boot \
  -o "$BUILD_DIR/tb_system_boot.vvp" \
  "$ROOT/rtl/cpu8080/vm80_wb.v" \
  "$ROOT/rtl/cpu8080/radio86rk_cpu.v" \
  "$ROOT/rtl/bus/radio86rk_bus_arbiter.v" \
  "$ROOT/rtl/memory/radio86rk_bram.v" \
  "$ROOT/rtl/memory/radio86rk_address_decoder.v" \
  "$ROOT/rtl/memory/radio86rk_monitor_rom.v" \
  "$ROOT/rtl/ppi8255/radio86rk_ppi8255.v" \
  "$ROOT/rtl/keyboard/radio86rk_keyboard_matrix.v" \
  "$ROOT/rtl/memory/radio86rk_system_bus.v" \
  "$ROOT/simulation/memory/tb_system_boot.v"

timeout 30s vvp "$BUILD_DIR/tb_system_boot.vvp"
