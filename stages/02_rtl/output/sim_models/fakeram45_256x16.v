// Behavioral simulation model of fakeram45_256x16 (nangate45 platform macro, LEF/LIB only).
// Single port, 1-cycle read latency, per-bit write mask. Simulation only: never synthesized.
// rd_out is updated only by a read; it goes X after a write so the RTL can't rely on holds.
module fakeram45_256x16 (
  output reg [16-1:0] rd_out,
  input      [8-1:0] addr_in,
  input                 we_in,
  input      [16-1:0] wd_in,
  input      [16-1:0] w_mask_in,
  input                 clk,
  input                 ce_in
);
  reg [16-1:0] mem [0:256-1];
  integer i;
  initial for (i = 0; i < 256; i = i + 1) mem[i] = {16{1'b0}};
  always @(posedge clk) begin
    if (ce_in) begin
      if (we_in) begin
        mem[addr_in] <= (wd_in & w_mask_in) | (mem[addr_in] & ~w_mask_in);
        rd_out <= {16{1'bx}};
      end else begin
        rd_out <= mem[addr_in];
      end
    end
  end
endmodule
