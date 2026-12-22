// Global output network (spec 4.3): selects one row-0 PE psum output port.
module gon #(
  parameter COLS = 14
) (
  input  [3:0]          sel,
  input  [COLS-1:0]     pout_valid,
  input  [COLS*16-1:0]  pout_data,
  output [COLS-1:0]     pout_ready,
  output                out_valid,
  output [15:0]         out_data,
  input                 out_ready
);
  assign out_valid = pout_valid[sel];
  assign out_data  = pout_data[sel*16 +: 16];
  genvar j;
  generate
    for (j = 0; j < COLS; j = j + 1) begin : g
      assign pout_ready[j] = out_ready & (sel == j);
    end
  endgenerate
endmodule
