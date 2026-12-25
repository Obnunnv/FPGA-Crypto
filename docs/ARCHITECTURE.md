# Architecture

## Project overview

This project implements an SPI-controlled hardware accelerator for **Ascon-AEAD128**, targeting a Digilent Basys 3 FPGA with an ESP32-WROOM-32 acting as the SPI host.

The design is being developed in layers:

1. SPI byte-level communication
2. Clock-domain crossing and buffering
3. Command packet parsing
4. Ascon-AEAD128 cryptographic datapath
5. Transaction orchestration and response transmission
6. FPGA constraints, hardware validation, and ESP32 integration

The current implementation is primarily Verilog RTL and simulation-driven. A successful simulation of an individual module does not, by itself, establish full algorithmic correctness or hardware readiness.

## Hardware roles

### ESP32-WROOM-32

The ESP32 is intended to act as the SPI master. It will:

- Assert chip select and provide the SPI clock.
- Send command packets containing the operation, lengths, key, nonce, associated data, and plaintext.
- Read the FPGA's response containing status, ciphertext, and the authentication tag.

### Digilent Basys 3

The FPGA is intended to act as the SPI slave and perform the Ascon-AEAD128 operation. The design uses separate clock domains for the SPI interface and the internal system logic.

## High-level data flow

```text
ESP32 SPI master
      |
      | MOSI / SCLK / CS
      v
SPI slave receiver
      |
      v
Asynchronous receive FIFO
      |
      v
Command packet parser
      |
      v
Transaction / block sequencer
      |
      +----> Ascon initialization
      |
      +----> Associated-data processing
      |
      +----> Plaintext encryption
      |
      +----> Finalization and tag generation
      |
      v
Response buffering / SPI transmitter
      |
      v
ESP32
```

The command parser and response path are still being developed. The diagram describes the intended architecture, not a claim that the complete end-to-end path is already operational.

## SPI interface

The SPI interface is being developed for **Mode 0**:

- CPOL = 0
- CPHA = 0
- The ESP32 is master.
- The FPGA samples MOSI on rising SCLK edges.
- The FPGA changes MISO on falling SCLK edges.
- Chip select is active-low.

`spi_slave.v` implements byte reception and transmission. `spi_fifo_bridge.v` connects received bytes to an asynchronous FIFO so the system clock domain can consume them independently of the SPI clock domain.

The current bridge simulation uses an inverted SCLK as the FIFO write clock. This allows the FIFO to sample the byte and valid signal after the SPI receiver registers them on the final rising edge. This is a simulation-verified implementation choice that still requires timing-constraint and clock-domain review before hardware use.

## Clock-domain crossing and buffering

`async_fifo.v` provides a dual-clock FIFO with:

- Binary read and write pointers
- Gray-coded pointer representations
- Two-stage pointer synchronizers
- Full and empty flags

The current default FIFO configuration is 16 entries with an 8-bit data width. Basic independent-clock ordering and readback have been simulated. Full/overflow behavior, reset release, and physical CDC constraints require additional verification.

## Ascon-AEAD128 datapath

The cryptographic core follows the five-word Ascon state:

```text
S = x0 || x1 || x2 || x3 || x4
```

Each word is 64 bits, giving a 320-bit state. The rate is 128 bits (`x0 || x1`) and the capacity is 192 bits (`x2 || x3 || x4`).

The implementation is based on **NIST SP 800-232, Ascon-Based Lightweight Cryptography Standards**, using Ascon-AEAD128.

### Implemented RTL blocks

| Module | Responsibility |
|---|---|
| `rotr64.v` | Parameterized 64-bit rotate-right operation |
| `ascon_sbox.v` | Ascon's bit-sliced nonlinear substitution layer |
| `ascon_add_constant.v` | Adds the round constant to the designated byte of the state |
| `ascon_linear.v` | Linear diffusion layer for the five state words |
| `ascon_round.v` | Combines constant addition, substitution, and diffusion |
| `ascon_permutation.v` | Iterative permutation controller supporting p12, p8, and p6 configurations |
| `ascon_initialize.v` | Initializes the state using IV, key, and nonce, then performs p12 and key injection |
| `ascon_associated_data.v` | Absorbs associated-data blocks using p8 and applies domain separation |
| `ascon_encrypt.v` | Absorbs plaintext, produces ciphertext, and handles the final partial block |
| `ascon_finalize.v` | Performs final key injection, p12, and authentication-tag generation |
| `ascon_aead128.v` | Coordinates the initialization, AD, encryption, and finalization modules |

### Algorithm flow

1. **Initialization**
   - Construct the initial state from the standardized IV, key, and nonce.
   - Apply p12.
   - XOR the key into the designated capacity words.

2. **Associated data**
   - Absorb each padded associated-data block into the 128-bit rate.
   - Apply p8 after each nonempty AD block.
   - Apply domain separation after AD processing.
   - Empty associated data skips the AD permutation path and still applies domain separation.

3. **Plaintext encryption**
   - XOR each complete plaintext block into the rate and emit the resulting rate as ciphertext.
   - Apply p8 after each complete, non-final block.
   - Pad and absorb the final partial block.
   - Emit only the number of ciphertext bytes represented by the final plaintext length.
   - The final partial block is not followed by p8. An empty final block is required when the plaintext length is an exact multiple of the rate.

4. **Finalization**
   - Inject the key into the designated state words.
   - Apply p12.
   - XOR the key with the final 128 state bits to produce the authentication tag.

## Byte ordering

The internal stream convention is that the first byte of an input block is carried in bits `[7:0]` of the 128-bit block bus.

The AD and encryption modules reorder the two 64-bit halves when mapping the byte stream into the state rate. This is intended to preserve the NIST byte-to-state convention. The packet parser stores AD and plaintext bytes with the first byte in the least-significant byte position of each packed buffer.

Byte ordering must be verified end-to-end with official known-answer tests and ESP32/FPGA loopback tests before the interface is considered stable.

## Command and response protocol

The initial command packet proposal is:

| Field | Size | Description |
|---|---:|---|
| Start marker | 2 bytes | `A5 5A` |
| Command | 1 byte | `01` for encryption |
| AD length | 2 bytes | Unsigned, big-endian byte count |
| Plaintext length | 2 bytes | Unsigned, big-endian byte count |
| Key | 16 bytes | 128-bit key |
| Nonce | 16 bytes | 128-bit nonce |
| Associated data | Variable | AD bytes |
| Plaintext | Variable | Plaintext bytes |

The initial parser limit is 256 bytes each for associated data and plaintext.

The proposed response is:

| Field | Size | Description |
|---|---:|---|
| Status | 1 byte | Transaction result |
| Ciphertext length | 2 bytes | Ciphertext byte count |
| Ciphertext | Variable | Encrypted data |
| Authentication tag | 16 bytes | 128-bit tag |

This packet format is an initial project protocol and may change as the parser, sequencer, and response transmitter are completed.

## Current implementation boundary

The SPI receiver, receive FIFO bridge, and individual Ascon processing modules have simulation results. The command parser has been drafted but still needs dedicated verification. The top-level transaction flow, block sequencer, response buffering, and complete ESP32-to-FPGA operation remain integration work.

No claim of cryptographic conformance should be made until the complete implementation passes official NIST known-answer tests.
