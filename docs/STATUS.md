# Project Status

Last updated: 2026-12-25

## Current milestone: packet engine multi-block simulation passed

The complete packet-processing and cryptographic chain has passed a multi-block simulation against the expected ciphertext and authentication tag.

### Implemented and tested

- Ascon permutation, including p12 and p8 use.
- Initialization, associated-data processing, encryption, and finalization modules.
- Packet command parser.
- Block sequencer, including partial and exact-block boundary handling.
- Integrated `ascon_aead128` wrapper.
- Integrated `ascon_packet_engine`.
- SPI Mode 0 slave: basic single-byte and multi-byte tests passed.
- Asynchronous FIFO: basic independent-clock write/read test passed.
- SPI-to-FIFO receive bridge: basic test passed.
- Packet engine synthesis completed successfully.

### Latest integration test

Input:
- AD length: 3 bytes
- Plaintext length: 18 bytes
- Key: `00..0F`
- Nonce: `10..1F`

Output:
- Ciphertext: `66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1`
- Tag: `7915AB4188784520AACC107FF4A82EC5`

Both matched the expected reference values. The testbench printed `MULTI-BLOCK TEST PASSED`.

### Important fix from this milestone

The block sequencer could remain in `SEND_PLAINTEXT` after the AEAD engine had completed. It now checks `engine_done` as an alternate completion indication in that state, allowing it to proceed to `WAIT_DONE` and assert its own `done`.

The testbench's first ciphertext comparison was also corrected to match the packed byte ordering:
`128'hC4941DCDDAD40A1CDCC601F42BD5D066`.

### Not yet completed

- Full SPI receive-to-packet-engine integration.
- FPGA-to-ESP32 response buffering/readback.
- ESP32 firmware.
- Physical wiring and hardware validation on Basys 3.
- Full FIFO overflow/underflow and CDC/timing review.
- Broader cryptographic and packet-boundary regression testing.

## Next immediate task

Write the Verilog top-level module connecting the SPI receive bridge/FIFO to `ascon_packet_engine`, then create an SPI-level integration testbench.
