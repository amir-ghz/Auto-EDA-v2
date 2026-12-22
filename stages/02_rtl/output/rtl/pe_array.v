// 12 x 14 PE array (spec 4.4): GIN fan-out, vertical psum chains, row 0 to the GON.
// start, reset and the PE configuration are re-registered once per row so the chip-wide
// broadcast is one flop-to-flop hop (start reaches the PEs one cycle after the engines;
// the earliest PE input, a psum read-back, needs >= 4 cycles, so this is safe).
module pe_array #(
  parameter ROWS = 12,
  parameter COLS = 14
) (
  input                    clk,
  input                    rst_n,
  input                    start,
  input  [3:0]             rows_act,
  input  [3:0]             cols_act,
  input                    first,
  input  [3:0]             cfg_sq, cfg_uq,
  input  [4:0]             cfg_p,
  input  [7:0]             cfg_nf,
  input  [9:0]             cfg_f,
  input  [3:0]             cfg_sh,
  output [ROWS*COLS-1:0]   en,
  // filter GIN
  input  [ROWS*COLS-1:0]   fv,
  input  [ROWS*16-1:0]     fd,
  output [ROWS*COLS-1:0]   fr,
  // ifmap GIN
  input  [ROWS*COLS-1:0]   iv,
  input  [ROWS*16-1:0]     id,
  output [ROWS*COLS-1:0]   ir,
  // psum GIN (into column heads)
  input  [ROWS*COLS-1:0]   sv,
  input  [ROWS*16-1:0]     sd,
  output [ROWS*COLS-1:0]   sr,
  // row 0 psum outputs to the GON
  output [COLS-1:0]        gv,
  output [COLS*16-1:0]     gd,
  input  [COLS-1:0]        gr,
  output                   busy
);
  wire [ROWS*COLS-1:0]    pov, por, piv, pir, pbusy;
  wire [ROWS*COLS*16-1:0] pod, pid;
  assign busy = |pbusy;
  genvar r, j;
  generate
    for (r = 0; r < ROWS; r = r + 1) begin : g_r
      wire head = (r == rows_act - 4'd1);
      reg        start_q, rst_q;
      reg [3:0]  sq_q, uq_q, sh_q;
      reg [4:0]  p_q;
      reg [7:0]  nf_q;
      reg [9:0]  f_q;
      always @(posedge clk) begin
        rst_q <= rst_n; start_q <= start & rst_n;
        sq_q <= cfg_sq; uq_q <= cfg_uq; p_q <= cfg_p; nf_q <= cfg_nf; f_q <= cfg_f; sh_q <= cfg_sh;
      end
      for (j = 0; j < COLS; j = j + 1) begin : g_c
        localparam integer I = r * COLS + j;
        assign en[I] = (r < rows_act) & (j < cols_act);
        if (r < ROWS - 1) begin : g_below
          assign piv[I]          = head ? (first | sv[I]) : pov[I + COLS];
          assign pid[16*I +: 16] = head ? (first ? 16'd0 : sd[16*r +: 16]) : pod[16*(I + COLS) +: 16];
          assign por[I + COLS]   = ~head & pir[I];
        end else begin : g_bottom
          assign piv[I]          = head & (first | sv[I]);
          assign pid[16*I +: 16] = first ? 16'd0 : sd[16*r +: 16];
        end
        assign sr[I] = head & ~first & pir[I];
        if (r == 0) begin : g_top
          assign gv[j]          = pov[I];
          assign gd[16*j +: 16] = pod[16*I +: 16];
          assign por[I]         = gr[j];
        end
        pe u_pe (
          .clk(clk), .rst_n(rst_q), .start(start_q), .en(en[I]),
          .cfg_sq(sq_q), .cfg_uq(uq_q), .cfg_p(p_q), .cfg_nf(nf_q),
          .cfg_f(f_q), .cfg_sh(sh_q),
          .filt_valid(fv[I]), .filt_data(fd[16*r +: 16]), .filt_ready(fr[I]),
          .ifm_valid(iv[I]),  .ifm_data(id[16*r +: 16]),  .ifm_ready(ir[I]),
          .pin_valid(piv[I]), .pin_data(pid[16*I +: 16]), .pin_ready(pir[I]),
          .pout_valid(pov[I]), .pout_data(pod[16*I +: 16]), .pout_ready(por[I]),
          .busy(pbusy[I]));
      end
    end
  endgenerate
endmodule
