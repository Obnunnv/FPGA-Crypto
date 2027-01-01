# Project status

## Hardware implementation

The repository has a complete synthesizable top-level hierarchy for SPI packet input, Ascon-AEAD128 encryption, and SPI response readback. `ascon_fpga_top` targets the Basys 3 xc7a35tcpg236-1 and exposes a response-ready GPIO on JA7. Successful response frames include status, ciphertext length, ciphertext, and tag. Parser errors produce status `01` and an empty result.

## Audit conclusions

- The round constant, S-box, diffusion, p12/p8 schedule, initialization, AD processing, plaintext processing, key injection, tag generation, and byte packing match NIST SP 800-232.
- The current KAT files check empty input, AD-only, plaintext-only, and AD plus plaintext. Their expected outputs match an independent SP 800-232 model.
- The 3-byte AD / 18-byte plaintext integration vector also matches: ciphertext `66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1`, tag `7915AB4188784520AACC107FF4A82EC5`.
- Added exact-16-byte and 17-byte AD/plaintext boundary vectors to the independent reference checker and a new sequential packet-engine boundary testbench.
- The top-level response-ready pin was missing, so an ESP32 had no deterministic hardware indication that crypto had finished. JA7 now reports it. SPI slave reset and receive-enable CDC handling were strengthened.
- Simulation-only `$display` calls were removed from synthesizable crypto RTL.

## Verification status

The in-repository simulation suite has not been run in this environment because Vivado/XSim and Icarus Verilog are not installed. An independent executable model was run with Node.js against the four checked-in KATs, the multi-block vector, and exact/partial boundary vectors; all seven matched. `fpga/sim/run_xsim.ps1` now provides a one-command runner for every testbench file when Vivado is installed. `fpga/vivado/build.tcl` performs synthesis, placement, routing, reports, and bitstream generation.

No new Vivado synthesis, implementation, or bitstream result is claimed. The prior status file's synthesis claim was historical and could not be reproduced here.

## Remaining hardware verification

- Run all XSim testbenches and resolve any test failures.
- Run the provided Vivado build and inspect timing, DRC, and utilization reports.
- Verify JA1–JA4 and JA7 wiring and response timing with the actual ESP32 and Basys 3.
- Stress asynchronous FIFO operation at the intended maximum SPI frequency and measure the board-level SPI timing.
