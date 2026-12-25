#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/monitor_rom"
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
iverilog -g2012 -Wall -s tb_monitor_rom_overlay \
  -o "$BUILD_DIR/tb_monitor_rom_overlay.vvp" \
  "$ROOT/rtl/memory/radio86rk_address_decoder.v" \
  "$ROOT/rtl/memory/radio86rk_monitor_rom.v" \
  "$ROOT/simulation/memory/tb_monitor_rom_overlay.v"

timeout 30s vvp "$BUILD_DIR/tb_monitor_rom_overlay.vvp"
