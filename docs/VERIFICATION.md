# Verification record

## Cryptographic reference check

An independent Node.js implementation of NIST SP 800-232 Ascon-AEAD128 was run against the values in the checked-in packet-engine KAT benches. It implements the round constants, bit-sliced S-box, word rotations, p12/p8 round selection, little-endian block mapping, padding, domain separation, and key injection independently of the RTL. Results:

| Case | AD | Plaintext | Ciphertext | Tag | Result |
|---|---|---|---|---|---|
| KAT 1 | empty | empty | empty | `4F9C278211BEC9316BF68F46EE8B2EC6` | Match |
| KAT 2 | `303132` | empty | empty | `D127CF7D2CD4DA8930616C70B3619F42` | Match |
| KAT 3 | empty | `000102` | `C8E3FE` | `3C67C7590E4D41685A032F5CBF5E91C6` | Match |
| KAT 4 | `303132` | `000102` | `46F0F5` | `962A7C0720BB8575FD33C5440C58A62F` | Match |
| Multi-block | `303132` | `202122232425262728292A2B2C2D2E2F3031` | `66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1` | `7915AB4188784520AACC107FF4A82EC5` | Match |
| Exact 16-byte boundary | `404142434445464748494A4B4C4D4E4F` | `606162636465666768696A6B6C6D6E6F` | `A50ABCAE3B75AE89721FF821D917768B` | `6ECE3F643D104E5FB282CA7D336A23C6` | Match |
| 17-byte boundary | `505152535455565758595A5B5C5D5E5F60` | `707172737475767778797A7B7C7D7E7F80` | `E219565B019A2D859E2CD956724E74AA79` | `EF0E48CBA8BA960DCEB1395F93E7E585` | Match |

The independent reference checker is `fpga/sim/check_reference_vectors.js` and runs with Node.js. It confirms the expected vectors and byte order. It does not execute the RTL.

## RTL testbench inventory

The testbench sources were inspected. They are not built into the hardware source set by `build.tcl`.

| Testbench | Main coverage |
|---|---|
| `ascon_add_constant_tb.v` | Round constant injection into x2 |
| `ascon_sbox_tb.v` | S-box sample values |
| `ascon_linear_tb.v` | Diffusion layer sample values |
| `ascon_round_tb.v` | Combined round sample values |
| `ascon_permutation_tb.v` | p12 permutation completion/output |
| `ascon_permuation_p8_tb.v` | Permutation instance configured for p8 (file/top name typo retained) |
| `ascon_initialize_tb.v` | Initialization sequencing |
| `ascon_associated_data_tb.v` | Empty and nonempty AD handling |
| `ascon_encrypt_tb.v` | Partial and full plaintext block behavior |
| `ascon_finalize_tb.v` | Final tag generation and completion |
| `ascon_block_sequencer_tb.v` | Empty, exact-block, partial, and multi-block sequencing |
| `ascon_command_parser_tb.v` | Request fields and payload byte capture |
| `ascon_packet_engine_tb.v` | Empty AD and plaintext packet |
| `ascon_packet_engine_tb_KAT1.v` | Empty AD/plaintext tag |
| `ascon_packet_engine_tb_KAT2.v` | AD-only tag |
| `ascon_packet_engine_tb_KAT3.v` | Plaintext-only ciphertext and tag |
| `ascon_packet_engine_tb_KAT4.v` | AD plus partial plaintext ciphertext and tag |
| `ascon_packet_engine_tb_Fullblock.v` | 3-byte AD and 18-byte plaintext integration |
| `ascon_packet_engine_tb_boundaries.v` | Sequential exact-16-byte and 17-byte AD/plaintext packet integration |
| `ascon_spi_top_tb.v` | SPI request, crypto, response readback, ready handshake, and unsupported-command status response |
| `spi_slave_tb.v` | SPI mode 0 byte transfer |
| `spi_fifo_bridge_tb.v` | SPI receive into async FIFO |
| `async_fifo_tb.v` | Independent-clock FIFO transfer |

These testbenches share duplicate module names among the packet KAT variants, so `run_xsim.ps1` compiles each test in an isolated directory.

## Hardware build

`fpga/vivado/build.tcl` selects `ascon_fpga_top`, reads all `fpga/rtl/*.v` files and the Basys 3 XDC, and runs synthesis through bitstream generation for `xc7a35tcpg236-1`. It writes timing, DRC, and utilization reports under the ignored `build/vivado` directory.

No Vivado, XSim, or Icarus executable was present during this audit. The simulation and Vivado scripts were therefore not executed. No synthesis, timing closure, resource utilization, bitstream, or physical-board success is claimed.

## Follow-up coverage

Current testbenches check selected KATs and one full SPI round-trip. They do not yet provide a complete randomized length sweep, malformed/truncated packet suite, repeated transaction/reset stress, FIFO full/underflow stress, or tag-failure path. These are appropriate next verification additions before production use.
