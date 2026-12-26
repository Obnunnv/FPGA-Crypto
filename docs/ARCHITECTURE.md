# ESP32 + FPGA Hardware Crypto

## System goal

Implement NIST SP 800-232 Ascon-AEAD128 on a Digilent Basys 3 FPGA, with an ESP32-WROOM-32 acting as the host over SPI.

## Current architecture

The digital packet-processing path is implemented and simulated:

`FIFO input → Packet parser → Block sequencer → Ascon-AEAD128 engine → ciphertext + tag`

The SPI receive path has been implemented and tested separately:

`SPI slave → SPI/FIFO bridge → asynchronous FIFO`

The complete SPI-to-crypto connection is the next integration task. The response path from FPGA back to ESP32 is not yet integrated.

## Main RTL blocks

- `ascon_packet_engine.v`: integrates the command parser, block sequencer, and AEAD wrapper.
- `ascon_command_parser.v`: recognizes the packet header and collects key, nonce, associated data, and plaintext.
- `ascon_block_sequencer.v`: divides AD and plaintext into 128-bit blocks and handles final-block conventions.
- `ascon_aead128.v`: sequences initialization, AD processing, encryption, and finalization.
- `ascon_initialize.v`: initializes the 320-bit state and performs p12.
- `ascon_associated_data.v`: absorbs AD using p8 and applies domain separation.
- `ascon_encrypt.v`: encrypts plaintext blocks and produces ciphertext.
- `ascon_finalize.v`: performs final key injection, p12, and tag generation.
- `spi_slave.v`: SPI Mode 0 slave.
- `async_fifo.v`: dual-clock FIFO.
- `spi_fifo_bridge.v`: connects SPI reception to the FIFO.

## Packet format

| Field | Size |
|---|---:|
| Start marker | 2 bytes (`A5 5A`) |
| Command | 1 byte (`01` = encrypt) |
| AD length | 2 bytes, big-endian |
| Plaintext length | 2 bytes, big-endian |
| Key | 16 bytes |
| Nonce | 16 bytes |
| Associated data | Variable |
| Plaintext | Variable |

The current parser and packet engine use this format. Confirm any future protocol changes in both RTL and firmware.

## SPI convention

SPI Mode 0: CPOL=0, CPHA=0. The ESP32 is master. The FPGA samples MOSI on rising SCLK edges and changes MISO on falling edges.

The SPI receive bridge and FIFO have passed separate simulations. Their clock-domain and timing behavior still requires review during full integration.
