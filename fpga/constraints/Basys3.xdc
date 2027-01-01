
set_property PACKAGE_PIN W5 [get_ports sys_clk]
set_property IOSTANDARD LVCMOS33 [get_ports sys_clk]
create_clock -add -name sys_clk_pin -period 10.00 [get_ports sys_clk]

# The ESP32 SPI clock is asynchronous to the Basys 3 system clock.
# The host must keep SCLK at or below 10 MHz.
create_clock -name spi_sclk -period 100.000 [get_ports sclk]
set_clock_groups -asynchronous \
    -group [get_clocks sys_clk_pin] \
    -group [get_clocks spi_sclk]

set_property PACKAGE_PIN U18 [get_ports reset]
set_property IOSTANDARD LVCMOS33 [get_ports reset]

set_property PACKAGE_PIN J1 [get_ports sclk]
set_property IOSTANDARD LVCMOS33 [get_ports sclk]

set_property PACKAGE_PIN L2 [get_ports cs_n]
set_property IOSTANDARD LVCMOS33 [get_ports cs_n]

set_property PACKAGE_PIN J2 [get_ports mosi]
set_property IOSTANDARD LVCMOS33 [get_ports mosi]

set_property PACKAGE_PIN G2 [get_ports miso]
set_property IOSTANDARD LVCMOS33 [get_ports miso]

# JA7 is the ready/status GPIO for the ESP32 host.
set_property PACKAGE_PIN H1 [get_ports response_available]
set_property IOSTANDARD LVCMOS33 [get_ports response_available]
