# Eyeriss-45 chip (stage 04). Trials override CHIP_PITCH / CHIP_DIE / CHIP_DENS on the make line.
export PLATFORM        = nangate45
export DESIGN_NAME     = eyeriss_top
export DESIGN_NICKNAME = eyeriss
CHIP_DIR               = /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config
PE_DIR                 = /home/user/amir/Auto-EDA-v2/stages/03_blocks/output/pe
RTL                    = /home/user/amir/Auto-EDA-v2/stages/02_rtl/output/rtl
# pe.v is NOT read: the PE is the hardened macro (pe.lef / pe_typ.lib / pe.gds)
export VERILOG_FILES   = $(filter-out $(RTL)/pe.v, $(wildcard $(RTL)/*.v))
export SDC_FILE        = $(CHIP_DIR)/constraint.sdc
export ADDITIONAL_LEFS = $(PE_DIR)/pe.lef $(PLATFORM_DIR)/lef/fakeram45_512x64.lef
export ADDITIONAL_LIBS = $(PE_DIR)/pe_typ.lib $(PLATFORM_DIR)/lib/fakeram45_512x64.lib
export ADDITIONAL_GDS  = $(PE_DIR)/pe.gds
export SYNTH_BLACKBOXES = pe

CHIP_PITCH ?= 172
CHIP_DIE   ?= 2480
CHIP_DENS  ?= 0.35
export CHIP_PITCH
export DIE_AREA        = 0 0 $(CHIP_DIE) $(CHIP_DIE)
export CORE_AREA       = 10 10 $(shell expr $(CHIP_DIE) - 10) $(shell expr $(CHIP_DIE) - 10)
export PLACE_DENSITY   = $(CHIP_DENS)

export MACRO_PLACEMENT_TCL = $(CHIP_DIR)/macro_place.tcl
export MACRO_PLACE_HALO    = 4 4
export MACRO_ROWS_HALO_X   = 4
export MACRO_ROWS_HALO_Y   = 4
export PDN_TCL             = $(CHIP_DIR)/pdn.tcl
export IO_CONSTRAINTS      = $(CHIP_DIR)/io.tcl
export MIN_ROUTING_LAYER   = metal2
export MAX_ROUTING_LAYER   = metal10
export TNS_END_PERCENT     = 100
export GDS_ALLOW_EMPTY     = fakeram.*
export HOLD_SLACK_MARGIN   = 0.04
# Second electrical-repair pass after global routing: removes max-cap/max-slew DRVs on the long
# cfg_* broadcast nets (stage 05 finding; trial cG). Values fixed in the script: 400 um / 40 % / 20 %.
export POST_GLOBAL_ROUTE_TCL = $(CHIP_DIR)/post_grt_repair.tcl
