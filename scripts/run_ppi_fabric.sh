#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/ppi_fabric"
mkdir -p "$BUILD_DIR"

command -v iverilog >/dev/null || {
  echo "ERROR: iverilog is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}
command -v vvp >/dev/null || {
  echo "ERROR: vvp is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}

iverilog -g2012 -Wall -s tb_ppi_fabric \
  -o "$BUILD_DIR/tb_ppi_fabric.vvp" \
  "$ROOT/rtl/ppi8255/radio86rk_ppi8255.v" \
  "$ROOT/rtl/ppi8255/radio86rk_ppi_fabric.v" \
  "$ROOT/simulation/ppi8255/tb_ppi_fabric.v"

timeout 30s vvp "$BUILD_DIR/tb_ppi_fabric.vvp"
