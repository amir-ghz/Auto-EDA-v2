// Filter loader (spec 4.7 step 2): FILT_N values from the 64-bit input port (lane 0 first),
// value n goes to PE row n / NF with tag (row, col = 0) on the filter GIN.
module filt_loader (
  input         clk,
  input         rst_n,
  input         start,
  input  [15:0] total,
  input  [7:0]  nf,
  input         in_valid,
  input  [63:0] in_data,
  output        in_ready,
  output        out_valid,
  output [3:0]  out_row,
  output [15:0] out_data,
  input         out_ready,
  output        busy
);
  reg        act, have;
  reg [63:0] word;
  reg [1:0]  lane;
  reg [15:0] cnt;
  reg [7:0]  rc;
  reg [3:0]  row;
  assign busy      = act;
  assign in_ready  = act & ~have;
  assign out_valid = act & have;
  assign out_row   = row;
  assign out_data  = word[16*lane +: 16];
  wire fire = out_valid & out_ready;
  always @(posedge clk) begin
    if (!rst_n) begin
      act <= 1'b0; have <= 1'b0;
    end else if (start) begin
      act <= (total != 16'd0); have <= 1'b0; lane <= 0; cnt <= 0; rc <= 0; row <= 0;
    end else begin
      if (in_valid & in_ready) begin have <= 1'b1; word <= in_data; lane <= 0; end
      if (fire) begin
        cnt  <= cnt + 16'd1;
        lane <= lane + 2'd1;
        if (lane == 2'd3) have <= 1'b0;
        if (rc == nf - 8'd1) begin rc <= 0; row <= row + 4'd1; end
        else rc <= rc + 8'd1;
        if (cnt == total - 16'd1) begin act <= 1'b0; have <= 1'b0; end
      end
    end
  end
endmodule
