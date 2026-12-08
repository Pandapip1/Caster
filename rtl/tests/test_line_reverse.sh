#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RTL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${TMPDIR:-/tmp}/caster_line_reverse_tb"

mkdir -p "${BUILD_DIR}"
iverilog -g2012 -I "${RTL_DIR}" \
    -o "${BUILD_DIR}/line_reverse_tb" \
    "${RTL_DIR}/line_reverse.v" \
    "${SCRIPT_DIR}/line_reverse_tb.v"
(cd "${BUILD_DIR}" && vvp ./line_reverse_tb)

# Both line buffers need a registered read port to map to block RAM
yosys -q -p "read_verilog ${RTL_DIR}/line_reverse.v; \
    chparam -set BUFDEPTH 10 line_reverse; hierarchy -top line_reverse; \
    proc; opt; memory -nomap; opt_clean; \
    select -assert-count 2 t:\$mem_v2 r:RD_CLK_ENABLE=1'1 %i"
echo "line_reverse: 2 block RAM buffers with registered read ports"
