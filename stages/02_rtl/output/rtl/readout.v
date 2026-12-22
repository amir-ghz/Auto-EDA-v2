// Ofmap readout (spec 4.7): N_OUT values from GLB port B starting at PS_BASE,
// ReLU (optional), RLC encode, 64-bit words to the output port.
module readout (
  input         clk,
  input         rst_n,
  input         start,
  input  [15:0] base,
  input  [15:0] n,
  input         relu,
  output        req,
  output [15:0] addr,
  input         gnt,
  input         rvalid,
  input  [15:0] rdata,
  output        out_valid,
  output [63:0] out_data,
  input         out_ready,
  output        busy
);
  reg        act;
  reg [15:0] a, issued, popped;
  reg [2:0]  occ;
  wire       fv;  wire [15:0] fd;
  wire       enc_rdy;
  wire       pop = fv & enc_rdy;
  assign req  = act & (issued != n) & (occ < 3'd4);
  assign addr = a;
  wire issue = req & gnt;
  wire last  = (popped == n - 16'd1);
  wire [15:0] v = (relu & fd[15]) ? 16'd0 : fd;
  always @(posedge clk) begin
    if (!rst_n) begin
      act <= 1'b0; occ <= 3'd0;
    end else begin
      occ <= occ + {2'd0, issue} - {2'd0, pop};
      if (start) begin
        act <= (n != 16'd0); a <= base; issued <= 0; popped <= 0;
      end else begin
        if (issue) begin a <= a + 16'd1; issued <= issued + 16'd1; end
        if (pop) begin
          popped <= popped + 16'd1;
          if (last) act <= 1'b0;
        end
      end
    end
  end
  eyr_fifo #(.W(16), .AW(2)) u_f (.clk(clk), .rst_n(rst_n), .clr(1'b0),
    .in_valid(rvalid), .in_data(rdata), .in_ready(),
    .out_valid(fv), .out_data(fd), .out_ready(enc_rdy));
  rlc_enc u_enc (.clk(clk), .rst_n(rst_n),
    .in_valid(fv), .in_data(v), .in_last(last), .in_ready(enc_rdy),
    .out_valid(out_valid), .out_data(out_data), .out_ready(out_ready));
  assign busy = act | out_valid;
endmodule
