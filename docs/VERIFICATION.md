# Verification Record

## Verification approach

Verification is performed at multiple levels: module testbenches, integrated packet-engine simulation, synthesis, and eventually physical board testing. A passing simulation is not evidence that the physical system has been validated.

## Completed tests

| Area | Test | Result |
|---|---|---|
| Linear diffusion | Known-input test | Passed |
| S-box | Module test | Passed |
| Round constant | Module test | Passed |
| Permutation | p12, p8, p6 simulations | Passed |
| Initialization | NIST-derived known-answer checks | Passed |
| Associated data | Empty and nonempty AD cases | Passed |
| Encryption | Empty and partial plaintext cases | Passed |
| Finalization | Tag comparisons | Passed |
| Block sequencer | Empty, exact-16-byte, 17-byte, and mixed cases | Passed |
| SPI slave | Single- and multi-byte Mode 0 tests | Passed |
| Async FIFO | Basic independent-clock transfer | Passed |
| SPI-to-FIFO bridge | Basic multi-byte transfer | Passed |
| Packet parser | Header/key/nonce/AD/plaintext parsing test | Passed |
| Packet engine | 3-byte AD, 18-byte plaintext integration test | Passed |
| Synthesis | Packet-engine synthesis | Completed successfully |

## Multi-block packet-engine test vector

- Command: `01`
- AD length: `0003`
- Plaintext length: `0012`
- Key: bytes `00` through `0F`
- Nonce: bytes `10` through `1F`
- AD: `303132`
- Plaintext: `202122232425262728292A2B2C2D2E2F3031`

Expected ciphertext:
`66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1`

Observed ciphertext:
`66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1`

Expected authentication tag:
`7915AB4188784520AACC107FF4A82EC5`

Observed authentication tag:
`7915AB4188784520AACC107FF4A82EC5`

Result: `MULTI-BLOCK TEST PASSED`.

## Known limitations and pending verification

- SPI receive, FIFO, and packet engine have not yet been verified as one continuous SPI-to-crypto path.
- SPI response transmission and buffering are not yet integrated.
- FIFO overflow/underflow behavior and CDC robustness need additional tests.
- The inverted-SCLK FIFO write-clock approach in the SPI bridge needs timing/CDC review.
- Physical Basys 3 operation and ESP32 communication have not yet been demonstrated.
- Additional KATs, boundary-length cases, malformed packet handling, and repeated transactions should be included in regression testing.

## Completion criteria for the next milestone

1. A testbench drives a complete packet through SPI pins.
2. The FPGA receives and parses the packet through the actual SPI/FIFO receive path.
3. The packet engine produces the expected ciphertext and tag.
4. No FIFO overflow, dropped bytes, or completion-handshake failures occur.
