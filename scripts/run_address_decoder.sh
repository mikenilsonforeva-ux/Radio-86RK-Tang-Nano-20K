#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build/address_decoder"
mkdir -p "$BUILD_DIR"

command -v iverilog >/dev/null || {
  echo "ERROR: iverilog is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}
command -v vvp >/dev/null || {
  echo "ERROR: vvp is required (Ubuntu: sudo apt install iverilog)" >&2
  exit 127
}

iverilog -g2012 -Wall -s tb_address_decoder \
  -o "$BUILD_DIR/tb_address_decoder.vvp" \
  "$ROOT/rtl/memory/radio86rk_address_decoder.v" \
  "$ROOT/simulation/memory/tb_address_decoder.v"

timeout 30s vvp "$BUILD_DIR/tb_address_decoder.vvp"
