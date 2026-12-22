# PE power grid: metal1 rails, metal4 vertical, metal5 horizontal and metal6 vertical straps.
# The metal6 straps are the macro's power pins; the chip drops vias from its metal7 straps.
add_global_connection -net {VDD} -inst_pattern {.*} -pin_pattern {^VDD$} -power
add_global_connection -net {VSS} -inst_pattern {.*} -pin_pattern {^VSS$} -ground
global_connect
set_voltage_domain -name {CORE} -power {VDD} -ground {VSS}
define_pdn_grid -name {grid} -voltage_domains {CORE} -pins {metal6}
add_pdn_stripe -grid {grid} -layer {metal1} -width {0.17} -pitch {2.4} -offset {0} -followpins
add_pdn_stripe -grid {grid} -layer {metal4} -width {0.48} -pitch {20.0} -offset {4}
add_pdn_stripe -grid {grid} -layer {metal5} -width {0.93} -pitch {20.0} -offset {4}
add_pdn_stripe -grid {grid} -layer {metal6} -width {0.93} -pitch {20.0} -offset {4}
add_pdn_connect -grid {grid} -layers {metal1 metal4}
add_pdn_connect -grid {grid} -layers {metal4 metal5}
add_pdn_connect -grid {grid} -layers {metal5 metal6}
# SRAM: its metal4 power pins connect up to the metal5 straps that cross it
define_pdn_grid -name {sram} -voltage_domains {CORE} -macro -cells {fakeram45_256x16} -halo {2.0 2.0 2.0 2.0}
add_pdn_connect -grid {sram} -layers {metal4 metal5}
