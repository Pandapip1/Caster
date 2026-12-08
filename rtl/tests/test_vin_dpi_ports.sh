#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RTL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${TMPDIR:-/tmp}/caster_vin_dpi_ports_tb"

mkdir -p "${BUILD_DIR}"
iverilog -g2012 -I "${RTL_DIR}" \
    -o "${BUILD_DIR}/vin_dpi_ports_tb" \
    "${RTL_DIR}/spartan6/vin_dpi.v" \
    "${SCRIPT_DIR}/vin_dpi_ports_tb.v" 2>&1 | tee "${BUILD_DIR}/elaborate.log"
# Port widths must match the bus vin.v connects
if grep -q "expects" "${BUILD_DIR}/elaborate.log"; then
    echo "FAIL: vin_dpi port width differs from vin.v's connection"
    exit 1
fi
(cd "${BUILD_DIR}" && vvp ./vin_dpi_ports_tb)
