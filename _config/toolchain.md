# Toolchain (facts, checked 2026-12-22)

- Machine: Linux, 128 cores, about 2 TB RAM. Shared with other users; leave some cores free.
- Container: `/home/user/eda/orfs.sif` (Apptainer 1.4.5). Run a tool with
  `apptainer exec /home/user/eda/orfs.sif <command>`. The image is read-only.
- Inside the container:
  - OpenROAD-flow-scripts (ORFS) at `/OpenROAD-flow-scripts`; the Makefile flow is in `flow/`,
    platforms in `flow/platforms/`, example designs in `flow/designs/`.
  - `openroad` and `sta` in `/OpenROAD-flow-scripts/tools/install/OpenROAD/bin`.
  - `yosys` 0.64 in `/usr/local/bin`, `klayout` in `/usr/bin`.
- Platforms available: asap7, gf180, ihp-sg13g2, nangate45, sky130hd, sky130hs.
  Use **nangate45** (FreePDK45 + Nangate Open Cell Library, metal1 to metal10).
- Memories: nangate45 ships `fakeram45_*` SRAM macros (LEF and liberty only, no internal layout):
  32x32, 32x64, 64x7, 64x15, 64x21, 64x32, 64x62, 64x64, 64x96, 64x124, 128x32, 128x116, 128x256,
  256x16, 256x32, 256x34, 256x48, 256x95, 256x96, 512x64, 1024x32, 2048x39 (words x bits).
- Simulation outside the container: `/home/user/eda/oss-cad-suite/bin` (Icarus Verilog 14
  `iverilog`/`vvp`, plus yosys).
- Python with numpy and Pillow: `/home/user/anaconda3/envs/isca/bin/python`.
