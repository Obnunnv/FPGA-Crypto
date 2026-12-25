# Verification Plan and Results

## Purpose

This document records what has been tested, the scope of each test, and what remains unverified.

Verification is divided into:

1. RTL functional simulation
2. Cryptographic known-answer testing
3. Integration testing
4. Synthesis and implementation checks
5. Physical FPGA and ESP32 testing

A module passing a limited simulation does not imply that the complete Ascon-AEAD128 implementation is correct.

## Current results

| Module / subsystem | Test performed | Result | Limitations |
|---|---|---|---|
| `ascon_sbox.v` | S-box Boolean behavior | Passed in simulation | Needs broader automated exhaustive comparison if not already included |
| `ascon_add_constant.v` | Round constant placement | Passed in simulation | Does not verify complete permutation |
| `ascon_linear.v` | Diffusion operation | Passed in simulation | Needs comparison against independent reference vectors |
| `ascon_permutation.v` | p12, p8, and p6 execution | Completed | Outputs have not yet been checked against official NIST KATs |
| `ascon_initialize.v` | Initialization transaction | Completed | Output not independently checked against a reference implementation |
| `ascon_associated_data.v` | Empty AD and one-block AD | Empty AD assertion passed; nonempty path completed | Nonempty output not compared to a reference value |
| `ascon_encrypt.v` | Five-byte final block and full-block path | Partial-block length check passed; full-block path completed | Ciphertext not independently checked against a reference value |
| `ascon_finalize.v` | Tag output relation | Passed | Test checks internal tag/state relation, not the correct NIST tag |
| `spi_slave.v` | One-byte and two-byte SPI transfer | Passed | Does not establish timing margin on physical hardware |
| `async_fifo.v` | Four-byte transfer with independent clocks | Passed | Full/overflow/underflow and reset corner cases still need tests |
| `spi_fifo_bridge.v` | Four-byte SPI receive into FIFO | Passed | Uses derived inverted SCLK; timing and CDC review required |
| `ascon_aead128.v` | Top-level transaction | Pending | Dedicated integrated testbench required |
| `ascon_command_parser.v` | Packet parsing | Pending | Compile and directed tests required |
| ESP32 ↔ Basys 3 | Physical end-to-end transaction | Pending | No hardware result recorded |

## Existing observed simulation outputs

### SPI slave

```text
First received:  3c
Second received: f0
First transmitted:  a5
Second transmitted: 69
MULTI-BYTE SPI TEST PASSED
```

### Asynchronous FIFO

```text
READ PASSED: a5
READ PASSED: 3c
READ PASSED: 69
READ PASSED: f0
ASYNC FIFO TEST PASSED
```

### SPI FIFO bridge

```text
READ PASSED: a5
READ PASSED: 3c
READ PASSED: 69
READ PASSED: f0
SPI FIFO BRIDGE TEST PASSED
```

### Associated data

The empty associated-data path matched the testbench's expected state and reported `Empty AD test PASSED`. The one-block AD transaction completed, but its resulting state was not compared against an independent expected value.

### Encryption

The five-byte final-block test produced a ciphertext length of five and reported `Partial block test PASSED`. The full-block path completed with a final empty block. These tests do not independently establish ciphertext correctness.

### Finalization

The finalization test checked the relationship between the emitted tag and the low 128 bits of the final state XORed with the key. It reported `Tag output test PASSED`. An independent expected tag comparison remains necessary.

## Required cryptographic verification

The next major correctness milestone is testing the integrated Ascon-AEAD128 implementation against official **NIST SP 800-232** known-answer test vectors.

At minimum, tests should cover:

- Empty associated data and empty plaintext
- Nonempty associated data and empty plaintext
- Empty associated data and nonempty plaintext
- Partial AD and plaintext blocks
- One or more complete 16-byte blocks
- Data lengths that are exact multiples of 16 bytes
- Multiple AD and plaintext blocks
- Different keys and nonces

For each vector, compare the complete ciphertext and 128-bit authentication tag byte-for-byte against the independent expected result.

The reference must use the standardized NIST SP 800-232 version of Ascon-AEAD128. Older Ascon submission variants may use different IVs, names, or conventions and must not be mixed with the standardized algorithm.

## Protocol and FIFO tests still required

### Command parser

- Valid packet with nonempty AD and plaintext
- Empty AD
- Empty plaintext
- Both AD and plaintext empty
- Maximum supported lengths
- Lengths exceeding the configured limit
- Invalid command
- Incorrect or interrupted start marker
- Back-to-back packets
- FIFO empty gaps during packet reception
- Byte ordering for key, nonce, AD, and plaintext

### FIFO and SPI bridge

- FIFO full behavior
- Overflow reporting
- Empty read behavior
- Reset while empty and while populated
- Different SPI and system clock ratios
- Chip-select transitions at byte boundaries
- Multiple consecutive SPI transactions
- Physical SPI timing on the Basys 3

## Synthesis and hardware verification

Before hardware use:

- Run RTL elaboration and synthesis for the integrated top level.
- Resolve inferred-latch, width, and unsupported construct warnings.
- Review timing constraints for system clock and SPI-derived clocking.
- Review CDC paths and synchronizer placement.
- Verify reset behavior across clock domains.
- Confirm Basys 3 pin assignments and I/O standards.
- Check resource utilization and timing after implementation.

On-board tests should begin with SPI loopback/known-byte transfers, then packet reception, and finally complete encryption transactions using known-answer vectors.

## Verification policy

Only record a test as **passed** when the testbench checks the intended behavior with explicit assertions or independently known expected values.

Use these labels consistently:

- **Passed:** The test's stated assertions and expected-value comparisons succeeded.
- **Completed:** The simulation ran to completion, but did not independently verify the output.
- **Pending:** The test has not yet been run.
- **Not verified:** There is insufficient evidence to claim correctness.

Do not describe the project as NIST-conformant or cryptographically verified until the integrated implementation passes the required known-answer tests.
