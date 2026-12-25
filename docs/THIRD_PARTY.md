# Third-party source attribution

## 1801BM1/vm80a — Wishbone i8080 core

- Original repository: https://github.com/1801BM1/vm80a
- Original file: wbc/rtl/vm80_wb.v
- Imported file: rtl/cpu8080/vm80_wb.v
- Upstream source blob SHA: d0649bda2743a1563609c07060da40cb653f3e4e
- Copyright: 2014–2018, 1801BM1
- License: Creative Commons Attribution 3.0 (CC-BY 3.0)
- License URL: https://creativecommons.org/licenses/by/3.0/
- Local modifications: added only the simulation directive `timescale 1ns/1ps` at the top of the vendored core to make simulator time units explicit; no CPU logic was changed. The project-specific wrapper is rtl/cpu8080/radio86rk_cpu.v.

The upstream source header and attribution must be retained in any redistribution. If the imported core is modified, document the changes and preserve attribution.
