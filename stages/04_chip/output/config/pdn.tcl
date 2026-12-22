# Eyeriss-45 chip power grid.
#  core: metal1 rails, metal4 vertical straps (20 um pitch so every 32 um channel has VDD and VSS),
#        metal7 horizontal straps.
#  PE macros: the chip metal7 straps cross each PE and drop vias onto its metal6 power pins.
#  GLB SRAMs: metal5/metal6 straps over the macro tied to its metal4 pins (platform style).
add_global_connection -net {VDD} -inst_pattern {.*} -pin_pattern {^VDD$} -power
add_global_connection -net {VSS} -inst_pattern {.*} -pin_pattern {^VSS$} -ground
global_connect
set_voltage_domain -name {CORE} -power {VDD} -ground {VSS}
define_pdn_grid -name {grid} -voltage_domains {CORE}
add_pdn_stripe -grid {grid} -layer {metal1} -width {0.17} -pitch {2.4} -offset {0} -followpins
add_pdn_stripe -grid {grid} -layer {metal4} -width {0.48} -pitch {20.0} -offset {2}
add_pdn_stripe -grid {grid} -layer {metal7} -width {1.40} -pitch {30.0} -offset {2}
add_pdn_connect -grid {grid} -layers {metal1 metal4}
add_pdn_connect -grid {grid} -layers {metal4 metal7}

define_pdn_grid -name {pe_grid} -voltage_domains {CORE} -macro -cells {pe} -halo {2.0 2.0 2.0 2.0}
add_pdn_connect -grid {pe_grid} -layers {metal6 metal7}

define_pdn_grid -name {glb_grid} -voltage_domains {CORE} -macro -cells {fakeram45_512x64} \
  -halo {2.0 2.0 2.0 2.0}
add_pdn_stripe -grid {glb_grid} -layer {metal5} -width {0.93} -pitch {10.0} -offset {2}
add_pdn_stripe -grid {glb_grid} -layer {metal6} -width {0.93} -pitch {10.0} -offset {2}
add_pdn_connect -grid {glb_grid} -layers {metal4 metal5}
add_pdn_connect -grid {glb_grid} -layers {metal5 metal6}
add_pdn_connect -grid {glb_grid} -layers {metal6 metal7}
