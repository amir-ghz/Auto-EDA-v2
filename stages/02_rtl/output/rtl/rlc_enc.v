// RLC encoder (spec 3). One pair (run, value) is emitted per input except a zero that
// extends a run (< 31) and is not the last value. Three pairs per word; term on the last.
module rlc_enc (
  input         clk,
  input         rst_n,
  input         in_valid,
  input  [15:0] in_data,
  input         in_last,
  output        in_ready,
  output        out_valid,
  output [63:0] out_data,
  input         out_ready
);
  reg [4:0]  run;
  reg [1:0]  np;
  reg [41:0] pk;               // up to two pending pairs
  reg        ov;
  reg [63:0] ow;
  assign in_ready  = ~ov;
  assign out_valid = ov;
  assign out_data  = ow;
  wire fire = in_valid & in_ready;
  wire emit = ~((in_data == 16'd0) & (run != 5'd31)) | in_last;
  wire [20:0] pair = {in_data, run};
  wire [62:0] full = (np == 2'd0) ? {42'd0, pair} :
                     (np == 2'd1) ? {21'd0, pair, pk[20:0]} : {pair, pk[41:0]};
  always @(posedge clk) begin
    if (!rst_n) begin
      run <= 5'd0; np <= 2'd0; pk <= 42'd0; ov <= 1'b0;
    end else begin
      if (ov & out_ready) ov <= 1'b0;
      if (fire) begin
        run <= emit ? 5'd0 : run + 5'd1;
        if (emit) begin
          if (np == 2'd2 || in_last) begin
            ov <= 1'b1; ow <= {in_last, full}; np <= 2'd0; pk <= 42'd0;
          end else begin
            np <= np + 2'd1; pk <= full[41:0];
          end
        end
      end
    end
  end
endmodule
