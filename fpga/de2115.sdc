# Quartus TimeQuest constraints for de2115_top
create_clock -name CLOCK_50 -period 20.000 [get_ports CLOCK_50]
derive_clock_uncertainty

# Buttons/switches are asynchronous and synchronized on chip
set_false_path -from [get_ports {KEY[*] SW[*]}]
# LEDs/HEX are human-speed
set_false_path -to   [get_ports {LEDR[*] LEDG[*] HEX*}]
