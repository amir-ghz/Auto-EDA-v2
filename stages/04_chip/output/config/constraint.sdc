# Eyeriss-45 chip: 5.0 ns (200 MHz). Host interface ports get 1.0 ns input/output delay.
create_clock -name clk -period 5.0 [get_ports clk]
set_clock_uncertainty 0.1 [get_clocks clk]
set_input_delay  1.0 -clock clk [delete_from_list [all_inputs] [get_ports clk]]
set_output_delay 1.0 -clock clk [all_outputs]
set_driving_cell -lib_cell BUF_X4 -pin Z [delete_from_list [all_inputs] [get_ports clk]]
set_load 0.02 [all_outputs]
