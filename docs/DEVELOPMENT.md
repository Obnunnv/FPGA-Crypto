# Development Guide

## Toolchain and hardware

- FPGA board: Digilent Basys 3
- Host MCU: ESP32-WROOM-32
- FPGA tool: AMD/Xilinx Vivado 2026.2
- Simulation: Vivado XSim
- Project location used during development: `C:/Users/Obsinun/FPGA_Crypto/`

## Source organization

- Synthesizable Verilog: `fpga/rtl`
- Testbenches: `fpga/tb`

## Development rules

1. Keep synthesizable RTL separate from testbenches.
2. Run the relevant module testbench after changing an RTL block.
3. Run the packet-engine integration test after changes affecting parsing, sequencing, or AEAD control.
4. Do not treat successful synthesis as proof of functional correctness.
5. Preserve the current SPI Mode 0 convention unless the protocol is deliberately changed.
6. Keep key, nonce, and packet data stable for the duration required by the current interfaces.

## Current verified packet-engine test

The multi-block test uses:
- Key bytes: `00` through `0F`
- Nonce bytes: `10` through `1F`
- Associated data: `30 31 32`
- Plaintext: `20` through `31` (18 bytes)

Expected ciphertext:
`66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1`

Expected tag:
`7915AB4188784520AACC107FF4A82EC5`

The testbench reports `MULTI-BLOCK TEST PASSED` and finishes at 1,385 ns in the recorded run.

## Next development task

Create the Verilog top-level integration that connects the existing SPI receive bridge/FIFO to `ascon_packet_engine`. Then add an integration testbench that sends the packet over SPI rather than injecting bytes directly into the packet engine's FIFO interface.

After receive-side integration, implement buffering and a defined SPI readback protocol for ciphertext, tag, status, and response length.
