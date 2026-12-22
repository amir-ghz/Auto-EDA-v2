# Second electrical-repair pass after ORFS global routing (stage 04 fix for max-cap DRVs).
# ORFS's own post-GRT repair_design leaves long cfg_* broadcast nets over the cap limit, and
# detailed-route extraction adds ~35 % more wire cap. This pass caps buffered wire length and
# over-fixes capacitance, then re-legalizes and re-routes only the touched nets.
puts "post_grt_repair: max_wire_length 400 um, cap_margin 40 %, slew_margin 20 %"
estimate_parasitics -global_routing
global_route -start_incremental
repair_design -max_wire_length 400 -cap_margin 40 -slew_margin 20 -verbose
detailed_placement
global_route -end_incremental
estimate_parasitics -global_routing
global_route -start_incremental
repair_timing -hold -hold_margin 0.04 -verbose
detailed_placement
check_placement -verbose
global_route -end_incremental
estimate_parasitics -global_routing
report_check_types -max_capacitance -max_slew -violators > $::env(REPORTS_DIR)/post_grt_repair_drv.rpt
report_worst_slack -max
report_worst_slack -min
write_guides $::env(RESULTS_DIR)/route.guide
