# RTL audit

Audited all Verilog sources under `fpga/rtl` and all testbench sources under `fpga/sim/tb` on the `main` checkout used for this work. The design implements NIST SP 800-232 Ascon-AEAD128 (little-endian mapping), not the earlier Ascon v1.2 AEAD128 profile.

## RTL components

| File / module | Audit result |
|---|---|
| `ascon_add_constant.v` / `ascon_add_constant` | Injects the 8-bit round constant into the low byte of x2, as required by the round definition. Width and slice are correct. |
| `ascon_sbox.v` / `ascon_sbox` | 64 parallel bit-slices implement the Ascon substitution layer. Verified through an independent full AEAD reference model. |
| `rotr64.v` / `rotr64` | Parameterized 64-bit rotate right. Used rotation parameters are in range and match the standardized diffusion layer. |
| `ascon_linear.v` / `ascon_linear` | Applies the five standard linear diffusion maps with the required rotations. |
| `ascon_diffusion.v` / `ascon_diffusion` | Entire source is block-commented and the module is not elaborated. It duplicates `ascon_linear`/state unpacking and is dead legacy source, not part of the hierarchy. |
| `ascon_round.v` / `ascon_round` | Correct constant → S-box → diffusion composition and x0–x4 ordering. |
| `ascon_permutation.v` / `ascon_permutation` | Runs one round per clock and selects the final 12 or 8 constants for p12/p8. Counter, round indexing, state update, and completion handshake are consistent for configured values. |
| `ascon_initialize.v` / `ascon_initialize` | Loads IV, key, and nonce; runs p12; XORs the key into x3/x4. Word-local byte mapping is consistent with SP 800-232. Removed simulation `$display` statements from synthesizable RTL. |
| `ascon_associated_data.v` / `ascon_associated_data` | Absorbs x0/x1 blocks with p8; the sequencer supplies 0x01 padding, including the extra padded block on exact boundaries; applies domain separation to x4. Empty AD takes only domain separation. |
| `ascon_encrypt.v` / `ascon_encrypt` | Absorbs x0/x1 plaintext, outputs only the requested final bytes, permutes nonfinal full blocks, and absorbs the final padded block without permuting it. Removed simulation `$display` statements from synthesizable RTL. |
| `ascon_finalize.v` / `ascon_finalize` | XORs key words into x2/x3, runs p12, and outputs x3/x4 XOR key in byte-string order. Removed simulation `$display` statements from synthesizable RTL. The reset is synchronous here while most crypto leaf FSMs use asynchronous reset; the common asserted reset behavior is functional, but reset-release timing remains a board check. |
| `ascon_aead128.v` / `ascon_aead128` | Sequences initialization, AD, encryption, and finalization through child busy/done handshakes. Interfaces are consistently gated by the owning phase. |
| `ascon_command_parser.v` / `ascon_command_parser` | Parses the documented marker, command, big-endian lengths, key, nonce, AD, and plaintext. Rejects unsupported commands and each field over `MAX_DATA_BYTES`. It has no timeout for truncated packets and no checksum; malformed/truncated stress coverage remains needed. |
| `ascon_block_sequencer.v` / `ascon_block_sequencer` | Divides AD and plaintext into 16-byte blocks and marks partial/exact-block endings correctly. Exact-block input sends a terminal empty padded block; it contributes no ciphertext bytes. |
| `ascon_packet_engine.v` / `ascon_packet_engine` | Correctly joins parser, sequencer, and AEAD interfaces. The buffers are bounded per AD/plaintext field by `MAX_DATA_BYTES`. |
| `spi_slave.v` / `spi_slave` | Mode 0 MSB-first byte receiver/transmitter. Found that global reset did not initialize the SPI-domain receiver, and the transmitter had a register process triggered by both SCLK falling and CS falling. Added global reset and moved the transmitter shift/index logic to one SCLK falling-edge process; the first output bit is presented combinationally while a byte is at bit count zero. CS_N remains an asynchronous per-transaction reset. |
| `async_fifo.v` / `async_fifo` | Standard binary/Gray pointer async FIFO with two-flop pointer synchronizers, registered full/empty, and asynchronous memory read. Added `ASYNC_REG` attributes to the pointer synchronizers. The existing depth is 16 bytes; overload and CDC margin need hardware stress testing. |
| `spi_fifo_bridge.v` / `spi_fifo_bridge` | Captures received bytes on the falling SCLK edge into the async FIFO and transfers them to the system clock domain. Added a two-stage SPI-domain synchronizer for `capture_enable`. The inverted-SCLK write clock is constrained as an asynchronous clock domain but should be checked in Vivado reports. |
| `ascon_spi_top.v` / `ascon_spi_top` | Integrates SPI receive, packet engine, ciphertext buffering, and response output. Added a response-available output and error response status. Response frame is `5A A5 status len_hi len_lo ciphertext tag`; one response must be consumed before another request. Buffer bounds cover 256 plaintext bytes. |
| `ascon_fpga_top.v` / `ascon_fpga_top` | Basys 3 physical top. It exposes system reset, SPI pins, and response-ready. It selects the integrated SPI top; simulation testbench logic is not instantiated in hardware. |

## Specification checks

The implementation matches SP 800-232 Algorithm 3: IV `00001000808C0001`; initial p12 and key injection into x3/x4; AD rate x0/x1, 0x01 padding and x4 domain separation; p8 after nonterminal full blocks; terminal plaintext padding; final key injection into x2/x3; p12; tag from x3/x4 XOR key. Round constants, S-box, and all five diffusion rotations were compared through the independent model. Four checked-in KATs, the checked-in 18-byte multi-block vector, and new exact-16-byte/17-byte AD and plaintext boundary vectors matched.

## Hardware and verification gaps

- The prior design had no externally visible completion indication. JA7 now carries `response_available` so an ESP32 can wait for completion before starting response readback.
- The XDC now declares 100 MHz system and 10 MHz SPI clocks as asynchronous. Host SCLK must not exceed 10 MHz for these constraints.
- Vivado/XSim/Icarus were unavailable here. No RTL simulation, synthesis, routed timing, utilization, or bitstream result was produced during this audit.
- Existing benches cover selected KATs, module behavior, one multi-block packet, sequential 16/17-byte boundary packets, and a SPI full round-trip including an unsupported-command status response. They lack broad randomized length sweeps, reset during activity, FIFO overflow/underflow stress, and truncated requests.
- No physical Basys 3 or ESP32 test has been performed.
