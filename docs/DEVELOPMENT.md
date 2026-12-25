# Development Guide

## Toolchain and hardware

- FPGA board: Digilent Basys 3
- FPGA toolchain: AMD/Xilinx Vivado 2026.2
- Host microcontroller: ESP32-WROOM-32
- RTL language: Verilog
- Simulation: Vivado XSim
- SPI mode: Mode 0

The Vivado project is maintained locally. The repository's RTL and testbench directories are organized under `fpga/`.

## Repository organization

The current project uses the following logical layout:

```text
FPGA-Crypto/
├── docs/
│   ├── ARCHITECTURE.md
│   ├── DEVELOPMENT.md
│   ├── STATUS.md
│   └── VERIFICATION.md
└── fpga/
    ├── rtl/
    │   ├── rotr64.v
    │   ├── ascon_sbox.v
    │   ├── ascon_add_constant.v
    │   ├── ascon_linear.v
    │   ├── ascon_round.v
    │   ├── ascon_permutation.v
    │   ├── ascon_initialize.v
    │   ├── ascon_associated_data.v
    │   ├── ascon_encrypt.v
    │   ├── ascon_finalize.v
    │   ├── ascon_aead128.v
    │   ├── spi_slave.v
    │   ├── async_fifo.v
    │   ├── spi_fifo_bridge.v
    │   └── ascon_command_parser.v
    └── tb/
        ├── ascon_*_tb.v
        ├── spi_slave_tb.v
        ├── async_fifo_tb.v
        └── spi_fifo_bridge_tb.v
```

This is a guide to the intended organization. Confirm the actual filenames in the working tree when adding or moving files.

## RTL development workflow

1. Add or update the RTL module under `fpga/rtl/`.
2. Add a focused testbench under `fpga/tb/`.
3. Add both files to the Vivado project.
4. Run **Run Simulation → Run Behavioral Simulation**.
5. Check the transcript for completion and assertion results.
6. Review waveforms when checking handshakes, state transitions, byte ordering, or clock-domain behavior.
7. Run synthesis after the module is stable.
8. Record what was tested and what remains unverified in `docs/VERIFICATION.md` and `docs/STATUS.md`.

A simulation that reaches `$finish` is not automatically a passing test. A test should compare outputs against independently calculated expected values or assert the required protocol behavior.

## Ascon implementation conventions

### State layout

The 320-bit state is represented as:

```text
{x0, x1, x2, x3, x4}
```

Each word is 64 bits. The rate is the upper 128 bits of the packed state, corresponding to `x0 || x1`.

### Input block byte layout

For AD and plaintext block interfaces, the first byte is placed in `[7:0]`, the second byte in `[15:8]`, and so on.

When absorbing into the state rate, the two 64-bit halves are reordered to match the state-word and byte convention. Do not remove or alter this mapping without rerunning byte-order tests and official known-answer tests.

### Block handling requirements

The upstream sequencer must prepare the blocks expected by the cryptographic modules.

**Associated data:**

- For nonempty AD, send all complete blocks and one padded final block.
- The final AD block is marked as final.
- An exact multiple of 16 bytes still requires an additional padding-only final block.
- Empty AD uses the explicit empty-AD path rather than sending a normal AD block.
- Domain separation is applied after AD processing.

**Plaintext:**

- Send complete non-final blocks with `plaintext_length = 16`.
- Send one final padded block with a length from 0 through 15.
- If the plaintext length is an exact multiple of 16, send a final empty block with length 0 after the complete non-final blocks.
- Empty plaintext is represented by a final empty block.
- The final block does not trigger p8.

These rules are important for correct handling of empty messages, partial blocks, and exact block multiples.

## SPI and clocking conventions

The SPI slave is configured for Mode 0:

- Sample MOSI on rising SCLK.
- Update MISO on falling SCLK.
- Use active-low chip select.

The current receive bridge writes the completed byte into the asynchronous FIFO using an inverted-SCLK write clock. This is needed by the current registered `rx_valid` timing. Treat the inverted clock as a derived clock that requires proper constraints and hardware timing review.

Do not assume that simulation alone proves metastability safety. Review synchronizer placement, reset behavior, FIFO pointer logic, and Vivado timing constraints before deployment.

## Coding conventions

- Keep synthesizable RTL in `fpga/rtl/`.
- Keep testbenches in `fpga/tb/`.
- Use separate modules for datapath functions and transaction control.
- Prefer focused testbenches with explicit checks.
- Keep testbench-only delays and `$display` statements out of synthesizable RTL.
- Avoid changing established byte-order conventions without updating tests.
- Keep RTL comments out unless they add information not evident from the code or interface.

## Recommended next development sequence

1. Compile and test `ascon_command_parser.v`.
2. Add parser tests for a normal packet, empty AD/plaintext, maximum lengths, and rejected oversized lengths.
3. Implement the block sequencer that converts parser buffers into padded AD and plaintext blocks.
4. Integrate the sequencer with `ascon_aead128`.
5. Add an end-to-end testbench using official NIST SP 800-232 known-answer vectors.
6. Implement response buffering and a reliable SPI transmit path.
7. Add top-level Basys 3 pin constraints and clock constraints.
8. Synthesize, implement, and test on the Basys 3.
9. Integrate the ESP32 firmware and verify complete transactions.

## Reference

The cryptographic specification is NIST SP 800-232, *Ascon-Based Lightweight Cryptography Standards*. Use the standardized Ascon-AEAD128 definition rather than older Ascon submission versions when checking constants, initialization, byte ordering, or test vectors.
