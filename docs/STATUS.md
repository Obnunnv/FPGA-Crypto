# Project Status

**Last updated:** 2026-12-25

## Summary

The project has progressed from individual Ascon permutation components to the main AEAD processing stages and a simulated SPI receive path. The current focus is moving from isolated modules toward packet parsing and complete transaction integration.

The RTL has meaningful simulation coverage, but the complete ESP32-to-FPGA encryption path has not yet been demonstrated. Cryptographic correctness is not yet established against official NIST known-answer vectors.

## Hardware and tools

| Item | Status |
|---|---|
| Basys 3 recognized by Vivado | Confirmed |
| Vivado project/toolchain | Set up; Vivado 2026.2 |
| ESP32-WROOM-32 target | Selected; firmware integration pending |
| SPI Mode 0 receiver | Implemented and simulated |
| Asynchronous receive FIFO | Implemented and basic-tested |
| SPI-to-FIFO bridge | Implemented and multi-byte simulated |
| FPGA pin and timing constraints | Further work required |
| On-board end-to-end test | Not yet completed |

## RTL implementation status

| Component | Status | Verification notes |
|---|---|---|
| 64-bit rotate-right | Implemented | Used by diffusion layer |
| Ascon S-box | Implemented | Tested against the implemented Boolean equations |
| Round constant addition | Implemented | Constant placement checked in simulation |
| Linear diffusion | Implemented | Simulated |
| Ascon round | Implemented | Combines the round transformations |
| p12 / p8 / p6 permutation controller | Implemented | All three configurations simulated; official vector comparison still needed |
| Initialization | Implemented | Simulation completes and returns the expected state shape; no independent KAT comparison yet |
| Associated data | Implemented | Empty-AD assertion passes; nonempty path completion tested |
| Plaintext encryption | Implemented | Partial-block behavior and full-block completion tested; independent ciphertext comparison still needed |
| Finalization | Implemented | Tag wiring relation tested; independent tag comparison still needed |
| AEAD top-level wrapper | Drafted | Integration and handshake behavior need dedicated testing |
| SPI slave | Implemented | One-byte and multi-byte loopback test passed |
| Asynchronous FIFO | Implemented | Basic independent-clock write/read ordering test passed |
| SPI FIFO bridge | Implemented | Four-byte receive test passed with inverted-SCLK FIFO write clock |
| Command packet parser | Drafted | Dedicated compile and testbench verification pending |
| AD/plaintext block sequencer | Not implemented | Required to feed correctly padded blocks to the AEAD modules |
| Response FIFO / SPI transmitter | Not implemented | Required for reliable FPGA-to-ESP32 response |
| ESP32 firmware | Not integrated | Packet generation and response handling pending |

## Recent simulation results

### SPI slave

The multi-byte SPI test received MOSI bytes `3C` and `F0`, and transmitted MISO bytes `A5` and `69`. The testbench reported `MULTI-BYTE SPI TEST PASSED`.

### Asynchronous FIFO

The FIFO test wrote and read `A5`, `3C`, `69`, and `F0` in order using independent clocks. The testbench reported `ASYNC FIFO TEST PASSED`.

### SPI FIFO bridge

The bridge test received and recovered four bytes in order: `A5`, `3C`, `69`, and `F0`. The final FIFO write pointer advanced to four, and the testbench reported `SPI FIFO BRIDGE TEST PASSED`.

### Ascon modules

- p12, p8, and p6 permutation simulations completed.
- Initialization simulation completed with `busy=0` and `done=1`.
- Empty associated-data test matched its explicit expected state.
- Nonempty associated-data and plaintext tests completed their transactions.
- Finalization test confirmed the implemented tag output relation.

These results establish module-level simulation progress. They do not establish full NIST conformance.

## Current protocol direction

The initial parser packet format uses:

- Start marker: `A5 5A`
- Command: `01` for encryption
- 16-bit big-endian AD length
- 16-bit big-endian plaintext length
- 16-byte key
- 16-byte nonce
- AD bytes
- Plaintext bytes

The initial parser buffer limit is 256 bytes for each data field. The proposed response contains a status byte, a 16-bit ciphertext length, ciphertext bytes, and a 16-byte authentication tag.

The packet format and parser are still subject to testing and revision.

## Main outstanding work

1. Verify the command parser with a dedicated testbench.
2. Implement the AD/plaintext block sequencer, including padding and exact-multiple handling.
3. Test the complete AEAD wrapper and all ready/valid handshakes.
4. Compare ciphertext and tag outputs against official NIST SP 800-232 known-answer vectors.
5. Implement response buffering and the SPI transmit path.
6. Add and review Basys 3 pin, clock, and CDC constraints.
7. Synthesize and implement the complete design.
8. Perform on-board testing with the ESP32.

## Current assessment

**Stage:** RTL development and subsystem integration.

The cryptographic processing stages and SPI receive subsystem are substantially drafted and have individual simulation results. The project is not yet at a verified end-to-end or hardware-demonstrated stage.
