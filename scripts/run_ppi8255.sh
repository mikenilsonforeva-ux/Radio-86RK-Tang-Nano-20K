#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

command -v iverilog >/dev/null 2>&1 || {
  echo "ERROR: Icarus Verilog is required (sudo apt install iverilog)"
  exit 1
}
command -v vvp >/dev/null 2>&1 || {
  echo "ERROR: vvp is required (install iverilog)"
  exit 1
}

OUT="$(mktemp)"
trap 'rm -f "$OUT"' EXIT

iverilog -g2012 -Wall -s tb_ppi8255 -o "$OUT" \
  rtl/ppi8255/radio86rk_ppi8255.v \
  simulation/tb_ppi8255.v
vvp "$OUT"
