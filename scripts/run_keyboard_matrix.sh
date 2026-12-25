#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/keyboard_matrix"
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
iverilog -g2012 -Wall -s tb_keyboard_matrix \
  -o "$BUILD_DIR/tb_keyboard_matrix.vvp" \
  "$ROOT/rtl/keyboard/radio86rk_keyboard_matrix.v" \
  "$ROOT/simulation/keyboard/tb_keyboard_matrix.v"

timeout 30s vvp "$BUILD_DIR/tb_keyboard_matrix.vvp"
