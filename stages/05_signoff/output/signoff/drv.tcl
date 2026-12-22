foreach lib {/OpenROAD-flow-scripts/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib /OpenROAD-flow-scripts/flow/platforms/nangate45/lib/fakeram45_512x64.lib /home/user/amir/Auto-EDA-v2/stages/03_blocks/output/pe/pe_typ.lib} { read_liberty $lib }
read_db /home/user/amir/Auto-EDA-v2/work/orfs/chip_cG/results/nangate45/eyeriss/base/6_final.odb
read_sdc /home/user/amir/Auto-EDA-v2/work/orfs/chip_cG/results/nangate45/eyeriss/base/6_final.sdc
read_spef /home/user/amir/Auto-EDA-v2/work/orfs/chip_cG/results/nangate45/eyeriss/base/6_final.spef
set_propagated_clock [all_clocks]
report_check_types -max_capacitance -max_slew -violators
puts "DRV_CHECK_DONE max_cap+max_slew violators listed above (none listed = 0)"
puts "max_slew_violations [sta::max_slew_violation_count] max_cap_violations [sta::max_capacitance_violation_count]"
