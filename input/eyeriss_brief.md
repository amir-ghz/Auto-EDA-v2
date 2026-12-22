# Brief: replicate MIT Eyeriss (JSSC 2017) on the open 45 nm kit

Build a clean-room RTL implementation of the Eyeriss convolutional-neural-network accelerator from
its published description and take it to a routed layout on nangate45. Then compare the result
with the published chip.

## Sources
- Y.-H. Chen, T. Krishna, J. S. Emer, V. Sze, "Eyeriss: An Energy-Efficient Reconfigurable
  Accelerator for Deep Convolutional Neural Networks," IEEE JSSC, vol. 52, no. 1, pp. 127–138,
  Jan. 2017, doi:10.1109/JSSC.2016.2616357. Table IV is the chip specification.
- Y.-H. Chen et al., "Eyeriss: An Energy-Efficient Reconfigurable Accelerator for Deep CNNs,"
  ISSCC 2016, slides (chip spec slide 38).
- Y.-H. Chen, J. Emer, V. Sze, "Eyeriss: A Spatial Architecture for Energy-Efficient Dataflow for
  Convolutional Neural Networks," ISCA 2016, pp. 367–379, doi:10.1145/3007787.3001177
  (the row-stationary dataflow).

## What the published chip has
- Process: TSMC 65 nm LP, 1P9M.
- 12 × 14 = 168 processing elements (PEs), 16-bit fixed point, row-stationary dataflow.
- Clock 200 MHz nominal (100–250 MHz range). Peak 168 MACs per cycle = 33.6 GMAC/s at 200 MHz.
- Per-PE scratchpads: ifmap 12 × 16 b, filter 224 × 16 b (SRAM), psum 24 × 16 b.
  Total 520 B per PE.
- Zero gating: a PE skips the multiply-accumulate when the ifmap value is zero.
- 108 KB global buffer (GLB) in 27 banks of 4 KB.
- Run-length compression (RLC) codec, 64-bit, on the off-chip data path.
- On-chip network: a global input network (GIN) and global output network (GON) that multicast
  data to PEs using (row ID, column ID) tags, plus local PE-to-PE links for psums.

## Published numbers to compare against
| Metric | Published |
|---|---|
| Logic size, all standard cells | 1,852k NAND2-equivalent gates, including the register scratchpads (ISSCC 2016 slides, chip spec) |
| Logic size, logic only | 1,176k NAND2-equivalent gates, SRAM and register scratchpads excluded (JSSC 2017, Table IV) |
| Core area | 3.5 mm × 3.5 mm = 12.25 mm² (65 nm) |
| Die area | 4.0 mm × 4.0 mm = 16.0 mm² with I/O pads |
| Clock | 200 MHz |
| Power | 278 mW at 1.0 V, 200 MHz (AlexNet CONV layers, measured silicon) |

## Acceptance bar
1. Bit-exact simulation against a golden model on a multi-channel 2-D convolution that exercises
   RLC compression and decompression, multicast delivery by row and column ID, row-stationary
   reuse and zero gating.
2. Hierarchical layout: the PE hardened once as a macro, then a chip with all PEs and GLB banks,
   routed with 0 detailed-router DRC violations and WNS ≥ 0 at a 5.0 ns clock (200 MHz).
3. Report logic size in NAND2-equivalent gates and core area measured at 45 nm. For the area
   comparison only, scale 45 nm area by (65/45)², and label that number as scaled.
4. Report power only as an indicative post-route estimate, never as a match to silicon.
