// RLC decoder (spec 3): 64-bit words of 3 x (run 5b, level 16b) + term bit
// -> stream of `count` 16-bit values. Discards pairs beyond `count`.
module rlc_dec (
  input         clk,
  input         rst_n,
  input         start,          // pulse: begin a stream of `count` values
  input  [15:0] count,
  input         in_valid,
  input  [63:0] in_data,
  output        in_ready,
  output        out_valid,
  output [15:0] out_data,
  input         out_ready,
  output        busy
);
  reg        act, have;
  reg [62:0] word;             // current pair in [20:0]
  reg [1:0]  pairs_left;       // pairs after the current one
  reg [4:0]  run_left;
  reg [15:0] remain;
  wire [15:0] lvl = word[20:5];
  assign busy      = act;
  assign in_ready  = act & ~have;
  assign out_valid = act & have;
  assign out_data  = (run_left != 5'd0) ? 16'd0 : lvl;
  wire fire = out_valid & out_ready;
  always @(posedge clk) begin
    if (!rst_n) begin
      act <= 1'b0; have <= 1'b0;
    end else if (start) begin
      act <= (count != 16'd0); have <= 1'b0; remain <= count;
    end else begin
      if (in_valid & in_ready) begin
        have <= 1'b1; word <= in_data[62:0]; pairs_left <= 2'd2; run_left <= in_data[4:0];
      end
      if (fire) begin
        remain <= remain - 16'd1;
        if (remain == 16'd1) begin
          act <= 1'b0; have <= 1'b0;
        end else if (run_left != 5'd0) begin
          run_left <= run_left - 5'd1;
        end else if (pairs_left == 2'd0) begin
          have <= 1'b0;
        end else begin
          pairs_left <= pairs_left - 2'd1;
          word       <= {21'd0, word[62:21]};
          run_left   <= word[25:21];
        end
      end
    end
  end
endmodule
