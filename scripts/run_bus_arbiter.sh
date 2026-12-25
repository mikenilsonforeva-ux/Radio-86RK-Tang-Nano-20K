#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/bus_arbiter"
mkdir -p "$BUILD_DIR"

command -v iverilog >/dev/null || {
  echo "ERROR: iverilog is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}
command -v vvp >/dev/null || {
  echo "ERROR: vvp is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}

iverilog -g2012 -Wall -s tb_bus_arbiter \
  -o "$BUILD_DIR/tb_bus_arbiter.vvp" \
  "$ROOT/rtl/bus/radio86rk_bus_arbiter.v" \
  "$ROOT/simulation/bus/tb_bus_arbiter.v"

timeout 30s vvp "$BUILD_DIR/tb_bus_arbiter.vvp"
