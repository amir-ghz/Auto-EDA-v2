# PE macro (stage 03). Trials override PE_W / PE_H / PE_DENS / PE_PERIOD on the make line.
export PLATFORM        = nangate45
export DESIGN_NAME     = pe
export DESIGN_NICKNAME = pe
PE_DIR                 = /home/user/amir/Auto-EDA-v2/stages/03_blocks/output/pe
export VERILOG_FILES   = /home/user/amir/Auto-EDA-v2/stages/02_rtl/output/rtl/pe.v /home/user/amir/Auto-EDA-v2/stages/02_rtl/output/rtl/eyr_fifo.v
export SDC_FILE        = $(PE_DIR)/constraint.sdc
export ADDITIONAL_LEFS = $(PLATFORM_DIR)/lef/fakeram45_256x16.lef
export ADDITIONAL_LIBS = $(PLATFORM_DIR)/lib/fakeram45_256x16.lib

PE_W    ?= 140
PE_H    ?= 140
PE_DENS ?= 0.60
export DIE_AREA        = 0 0 $(PE_W) $(PE_H)
export CORE_AREA       = 2 2 $(shell expr $(PE_W) - 2) $(shell expr $(PE_H) - 2)
export PLACE_DENSITY   = $(PE_DENS)

# filter-spad SRAM placed by hand (pins face the logic)
export MACRO_PLACEMENT_TCL = $(PE_DIR)/macro_place.tcl
export MACRO_PLACE_HALO    = 4 4
# PE uses metal1-metal6; power pins are its metal6 straps (the chip ties them to metal7)
export PDN_TCL             = $(PE_DIR)/pdn.tcl
export MIN_ROUTING_LAYER   = metal2
# the platform config.mk hard-sets MAX_ROUTING_LAYER = metal10 after this file: override it
override export MAX_ROUTING_LAYER = metal6
export IO_PLACER_H         = metal3
export IO_PLACER_V         = metal4
export IO_CONSTRAINTS      = $(PE_DIR)/io.tcl

export TNS_END_PERCENT     = 100
export GDS_ALLOW_EMPTY     = fakeram.*
