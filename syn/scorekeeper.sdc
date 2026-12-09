# Timing constraints. The real clock is 32.768 kHz (30.5 us), which is trivially
# met. Constrain at 10 MHz to leave margin and keep the tools honest.
create_clock -name clk -period 100 [get_ports clk]
set_clock_uncertainty 1 [get_clocks clk]

# Buttons/switch are asynchronous (synchronized on chip) -> no real timing path
set_false_path -from [get_ports {btn_* sw_view rst_n}]

# Outputs drive LEDs/display -> human-speed, relaxed
set_output_delay 10 -clock clk [all_outputs]
set_load 0.05 [all_outputs]
