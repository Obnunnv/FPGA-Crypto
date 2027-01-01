# FPGA and ESP32 architecture

## Hardware path

`ESP32 SPI master → SPI Mode 0 slave → async FIFO → packet parser → block sequencer → Ascon-AEAD128 → response buffer → SPI readback`

The Basys 3 top is `ascon_fpga_top`. `sys_clk` is the board's 100 MHz oscillator. The ESP32 supplies `sclk`, `cs_n`, and `mosi`; the FPGA returns `miso`. `response_available` is a level output on JA7 and stays high until a response read transaction ends. Connect JA1–JA4 to SPI and JA7 to an ESP32 input. `reset` is active high on the center button.

The input protocol is one complete SPI transaction per request:

| Field | Bytes | Encoding |
|---|---:|---|
| Marker | 2 | `A5 5A` |
| Command | 1 | `01` encrypt |
| AD length | 2 | Big endian, 0–256 |
| Plaintext length | 2 | Big endian, 0–256 |
| Key | 16 | Byte order as sent |
| Nonce | 16 | Byte order as sent |
| AD | variable | Byte order as sent |
| Plaintext | variable | Byte order as sent |

The response is read in a new SPI transaction after `response_available` rises:

| Field | Bytes | Meaning |
|---|---:|---|
| Marker | 2 | `5A A5` |
| Status | 1 | `00` success; `01` packet/command error |
| Ciphertext length | 2 | Big endian |
| Ciphertext | length | Same byte order as plaintext |
| Tag | 16 | Network/display byte order |

The frame is full duplex, so the ESP32 clocks zero bytes while reading. The FPGA releases `response_available` when the read transaction ends. A new request should be sent only after consuming the previous response.

## Crypto datapath

`ascon_packet_engine` joins the parser, sequencer, and `ascon_aead128`. The AEAD wrapper runs p12 initialization, p8 associated-data and plaintext absorption, and p12 finalization. State words are x0 through x4 from most significant to least significant in the packed 320-bit vector. Input key, nonce, AD, and plaintext bytes are mapped to the SP 800-232 little-endian word convention. The public key/nonce and tag byte strings use first-byte-at-most-significant-bit-vector positions, with word-local byte reversal at the crypto boundary.

The sequencer intentionally emits a final empty padded block after an exact 16-byte boundary, and for empty plaintext. That implements the standard's separate terminal padded block without emitting ciphertext for padding bytes.

## Clocks and reset

The crypto and packet path runs on the 100 MHz system clock. SPI is an independent 10 MHz maximum input clock. The SPI byte receiver runs on SCLK rising edges and the FIFO write side runs on the following falling edge so the completed byte is stable before it is committed. FIFO pointers cross domains in Gray code through two marked synchronizer stages. The write-enable control is synchronized into the SPI clock domain. The FIFO and SPI slave accept active-high global reset; CS deassertion also clears per-transaction SPI state.

The XDC declares both clocks and marks the two domains asynchronous. The 10 MHz SPI maximum is an interface requirement for this constraint set; use a slower clock if the board wiring or host timing requires it.
