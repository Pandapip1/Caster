# Changes on branch `ours` (fork of https://gitlab.com/zephray/Caster at de58ccf)

Each change is its own commit, also on a topic branch based on upstream de58ccf, for sending upstream.

| Commit | Branch | Change | Test |
|---|---|---|---|
| 3f553d4 | fix/vin-cdc | vin: expected timing CSRs synchronised into the timing monitor clocks | rtl/tests/test_vin_cdc.sh (41 setup / hold violations before) |
| d64955d | fix/vin-cdc | vin: source select synchronised into the input pixel clock (data mux, vi_fifo write enable) | rtl/tests/test_vin_cdc.sh (13 violations before) |
| 7cf493e | fix/vin-cdc | vin: timing monitor reset (rst or loss of lock) released in the monitor clock | rtl/tests/test_vin_cdc.sh (3 + 3 violations before) |
| 0d5b34a | fix/line-reverse-bram (d53f707) | line_reverse: registered read port per buffer, so both buffers map to block RAM | rtl/tests/test_line_reverse.sh (Yosys check fails before; behaviour unchanged) |
| 73d0343 | fix/line-reverse-first-word (160270a) | line_reverse: every word of the line comes out, last to first (the first word was dropped and the last repeated) | rtl/tests/test_line_reverse.sh (line_reverse_tb fails before) |
| 7c7b3d3 + test | fix/vin-dpi-port-width (65bbaff; supersedes fix/vin-dpi-pixel-width) | vin_dpi: dpi_pixel port 18 bits, as vin drives and vin_dpi reads | rtl/tests/test_vin_dpi_ports.sh (fails before) |

Nothing has been sent upstream.
