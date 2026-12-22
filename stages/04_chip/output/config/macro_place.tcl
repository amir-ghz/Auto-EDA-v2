# Eyeriss-45 macro placement (all 195 macros fixed by hand).
#  - 27 GLB banks (fakeram45_512x64, R0, pins on the left edge) in two rows at the bottom
#  - controller / top-level logic strip above the GLB
#  - 12 x 14 PE array above; PE row 0 at the bottom (next to the GON/psum writer).
#    PEs are mirrored (MX) so pout (top edge in the PE) faces the row below and pin faces up:
#    the psum hop pout(r+1) -> pin(r) runs between facing edges.
# Coordinates are snapped: x to 5.32 um (M2 0.19 and M4/M6 0.28 tracks), y to 2.8 um (rows).
set P  $::env(CHIP_PITCH)
proc snapx {v} { return [expr {round($v / 5.32) * 5.32}] }
proc snapy {v} { return [expr {round($v / 2.8) * 2.8}] }
set x0 [snapx 45.0]
set yA [snapy 40.0]
set yB [snapy [expr {$yA + 113.4 + 25.0}]]
set yP [snapy [expr {$yB + 113.4 + 70.0}]]
set block [ord::get_db_block]
set npe 0; set nglb 0
foreach inst [$block getInsts] {
  set m [[$inst getMaster] getName]
  set n [$inst getName]
  if {$m eq "pe" && [regexp {g_r\\?\[(\d+)\\?\]\.g_c\\?\[(\d+)\\?\]} $n -> r c]} {
    place_macro -macro_name $n -location [list [snapx [expr {$x0 + $c * $P}]] [snapy [expr {$yP + $r * $P}]]] -orientation MX
    incr npe
  } elseif {$m eq "fakeram45_512x64" && [regexp {g_bank\\?\[(\d+)\\?\]} $n -> k]} {
    if {$k < 14} { set x [expr {$x0 + $k * $P}]; set y $yA } else { set x [expr {$x0 + ($k - 14) * $P}]; set y $yB }
    place_macro -macro_name $n -location [list [snapx $x] $y] -orientation R0
    incr nglb
  }
}
puts "macro_place.tcl: placed $npe PE and $nglb GLB macros (pitch $P, array origin y $yP)"
if {$npe != 168 || $nglb != 27} { error "macro_place.tcl: expected 168 PE and 27 GLB macros" }
