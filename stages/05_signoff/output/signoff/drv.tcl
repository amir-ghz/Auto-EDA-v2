foreach lib {/OpenROAD-flow-scripts/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib /OpenROAD-flow-scripts/flow/platforms/nangate45/lib/fakeram45_512x64.lib /home/user/amir/Auto-EDA-v2/stages/03_blocks/output/pe/pe_typ.lib} { read_liberty $lib }
read_db /home/user/amir/Auto-EDA-v2/work/orfs/chip_cE/results/nangate45/eyeriss/base/6_final.odb
read_sdc /home/user/amir/Auto-EDA-v2/work/orfs/chip_cE/results/nangate45/eyeriss/base/6_final.sdc
read_spef /home/user/amir/Auto-EDA-v2/work/orfs/chip_cE/results/nangate45/eyeriss/base/6_final.spef
set_propagated_clock [all_clocks]
report_check_types -max_capacitance -max_slew -violators
