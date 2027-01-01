# Development guide

## Toolchain and target

- FPGA: Digilent Basys 3, Artix-7 `xc7a35tcpg236-1`
- Host: ESP32-WROOM-32 SPI master
- Vivado: 2026.2 recommended
- Simulation: Vivado XSim

## Source organization

- Synthesizable RTL: `fpga/rtl`
- Testbenches: `fpga/sim/tb`
- Constraints: `fpga/constraints/Basys3.xdc`
- Hardware build: `fpga/vivado/build.tcl`

## Build and simulation

From PowerShell with Vivado in `PATH`:

```powershell
vivado -mode batch -source fpga/vivado/build.tcl
.\fpga\sim\run_xsim.ps1
node fpga/sim/check_reference_vectors.js
```

The build script targets `ascon_fpga_top`, runs synthesis, placement, routing, timing/DRC/utilization reports, and writes a bitstream to `build/vivado`. The simulation script compiles each testbench in isolation because several KAT benches reuse the same module name. Review test output for its explicit PASS/FAIL message; some older directed benches report failure in text instead of returning a failing simulator status.

## Protocol and wiring

Connect JA1 to SCLK, JA2 to CS_N, JA3 to MOSI, JA4 to MISO, and JA7 to the host's `response_available` input. The host should wait for `response_available` high, clock the response in a new SPI transaction using Mode 0, then wait for the signal to return low before sending another request. Request and response formats are documented in `ARCHITECTURE.md`. The XDC constrains SCLK to a 10 MHz maximum.

## Verification expectations

1. Run the entire XSim suite after RTL changes.
2. Run the Vivado build and review timing, DRC, and utilization reports.
3. Do not treat a software reference or successful synthesis as proof of RTL function.
4. Do not claim Basys 3 verification until the design has been programmed and exercised on the board with the ESP32.
