# Independent signoff measurement of a finished ORFS run (stage 05).
# env: ODB SDC SPEF LIBS (space separated) OUT (json path)
foreach lib $::env(LIBS) { read_liberty $lib }
read_db $::env(ODB)
read_sdc $::env(SDC)
if {[file exists $::env(SPEF)]} { read_spef $::env(SPEF) }
set_propagated_clock [all_clocks]
source /OpenROAD-flow-scripts/flow/platforms/nangate45/setRC.tcl
set block [ord::get_db_block]
set dbu [$block getDbUnitsPerMicron]
set die [$block getDieArea]; set core [$block getCoreArea]
proc um2 {box dbu} { expr {double([$box dx]) * [$box dy] / $dbu / $dbu} }
set n_pe 0; set n_glb 0; set n_other_macro 0; set a_std 0.0; set n_std 0; set a_fill 0.0; set a_tap 0.0
set nand2 0.0
foreach inst [$block getInsts] {
  set m [$inst getMaster]; set nm [$m getName]
  set a [expr {double([$m getWidth]) * [$m getHeight] / $dbu / $dbu}]
  if {[$m isBlock]} {
    if {$nm eq "pe"} { incr n_pe } elseif {$nm eq "fakeram45_512x64"} { incr n_glb } else { incr n_other_macro }
  } elseif {[string match FILLCELL* $nm]} { set a_fill [expr {$a_fill + $a}]
  } elseif {[string match TAPCELL* $nm]} { set a_tap [expr {$a_tap + $a}]
  } else { set a_std [expr {$a_std + $a}]; incr n_std }
  if {$nm eq "NAND2_X1"} { set nand2 $a }
}
set wns [sta::worst_slack -max]
set tns [sta::total_negative_slack -max]
set whs [sta::worst_slack -min]
set fmax_mhz [expr {1000.0 / (5.0 - $wns)}]
report_power > $::env(OUT).power.txt
set pw [sta::design_power [sta::cmd_scene]]
set fh [open $::env(OUT) w]
puts $fh [format {{"die_um": [%.3f, %.3f], "die_um2": %.1f, "core_um": [%.3f, %.3f], "core_um2": %.1f,
 "pe_macros": %d, "glb_macros": %d, "other_macros": %d,
 "stdcell_count": %d, "stdcell_area_um2": %.1f, "tap_area_um2": %.1f, "fill_area_um2": %.1f,
 "nand2_x1_area_um2": %.4f,
 "setup_wns_ns": %.4f, "setup_tns_ns": %.4f, "hold_ws_ns": %.4f, "fmax_mhz_from_wns": %.1f,
 "power_total_w": %.6f, "power_internal_w": %.6f, "power_switching_w": %.6f, "power_leakage_w": %.6f}} \
  [expr {[$die dx]/double($dbu)}] [expr {[$die dy]/double($dbu)}] [um2 $die $dbu] \
  [expr {[$core dx]/double($dbu)}] [expr {[$core dy]/double($dbu)}] [um2 $core $dbu] \
  $n_pe $n_glb $n_other_macro $n_std $a_std $a_tap $a_fill $nand2 \
  $wns $tns $whs $fmax_mhz [lindex $pw 3] [lindex $pw 0] [lindex $pw 1] [lindex $pw 2]]
close $fh
report_checks -path_delay max -format full_clock_expanded > $::env(OUT).setup.txt
report_checks -path_delay min -format full_clock_expanded > $::env(OUT).hold.txt
puts "signoff written to $::env(OUT)"
