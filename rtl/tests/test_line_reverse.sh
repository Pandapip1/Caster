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
