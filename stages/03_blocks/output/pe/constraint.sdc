# PE macro constraints: 5.0 ns (200 MHz) target.
# Handshake inputs arrive late (they pass through top-level GIN multicast logic), so they get
# 2.5 ns input delay; the PE drives every output from a flop, so outputs get 1.5 ns.
# cfg_* are written by the host only while the array is idle; they still get 1.0 ns here.
set clk_period 5.0
create_clock -name clk -period $clk_period [get_ports clk]
set_clock_uncertainty 0.1 [get_clocks clk]
set hs_in [get_ports {filt_valid filt_data* ifm_valid ifm_data* pin_valid pin_data* pout_ready start en rst_n}]
set cfg_in [get_ports {cfg_*}]
set_input_delay  2.5 -clock clk $hs_in
set_input_delay  1.0 -clock clk $cfg_in
set_output_delay 1.5 -clock clk [all_outputs]
set_driving_cell -lib_cell BUF_X2 -pin Z [delete_from_list [all_inputs] [get_ports clk]]
set_load 0.01 [all_outputs]
