#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/memory_fabric"
mkdir -p "$BUILD_DIR"

command -v iverilog >/dev/null || {
  echo "ERROR: iverilog is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}
command -v vvp >/dev/null || {
  echo "ERROR: vvp is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}

iverilog -g2012 -Wall -s tb_memory_fabric \
  -o "$BUILD_DIR/tb_memory_fabric.vvp" \
  "$ROOT/rtl/bus/radio86rk_bus_arbiter.v" \
  "$ROOT/rtl/memory/radio86rk_bram.v" \
  "$ROOT/rtl/memory/radio86rk_memory_fabric.v" \
  "$ROOT/simulation/memory/tb_memory_fabric.v"

timeout 30s vvp "$BUILD_DIR/tb_memory_fabric.vvp"
