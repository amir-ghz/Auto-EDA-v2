# PE pin plan: psum chain vertical (pin_* bottom, pout_* top), GIN inputs on the left,
# clock/control/config on the right.
proc pe_bus {name w} { set l {}; for {set i 0} {$i < $w} {incr i} { lappend l "${name}\[$i\]" }; return $l }
set_io_pin_constraint -region bottom:* -pin_names [concat pin_valid pin_ready [pe_bus pin_data 16]]
set_io_pin_constraint -region top:*    -pin_names [concat pout_valid pout_ready [pe_bus pout_data 16]]
set_io_pin_constraint -region left:*   -pin_names [concat filt_valid filt_ready [pe_bus filt_data 16] \
                                                   ifm_valid ifm_ready [pe_bus ifm_data 16]]
set_io_pin_constraint -region right:*  -pin_names [concat clk rst_n start en busy \
  [pe_bus cfg_sq 4] [pe_bus cfg_uq 4] [pe_bus cfg_p 5] [pe_bus cfg_nf 8] [pe_bus cfg_f 10] [pe_bus cfg_sh 4]]
