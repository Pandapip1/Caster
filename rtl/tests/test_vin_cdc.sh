#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RTL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
MULIB_DIR="${RTL_DIR}/mulib/rtl"
BUILD_DIR="${TMPDIR:-/tmp}/caster_vin_cdc_tb"

mkdir -p "${BUILD_DIR}"
iverilog -g2012 -I "${RTL_DIR}" -I "${MULIB_DIR}" \
    -o "${BUILD_DIR}/vin_cdc_tb" \
    "${RTL_DIR}/spartan6/vin.v" \
    "${RTL_DIR}/spartan6/vin_dpi.v" \
    "${RTL_DIR}/spartan6/vin_colormixer.v" \
    "${RTL_DIR}/spartan6/video_timing_monitor.v" \
    "${RTL_DIR}/rgb2y.v" \
    "${MULIB_DIR}/baseip/generic/mu_dsync.v" \
    "${MULIB_DIR}/baseip/generic/mu_dbsync.v" \
    "${SCRIPT_DIR}/vin_cdc_models.v" \
    "${SCRIPT_DIR}/vin_cdc_tb.v"
(cd "${BUILD_DIR}" && vvp ./vin_cdc_tb)
