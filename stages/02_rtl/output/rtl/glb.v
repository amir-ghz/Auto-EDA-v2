// Global buffer (spec 4.5): 27 banks x fakeram45_512x64 (4 KB each) = 108 KB.
// Value-granular (16 b) access on two ports. Address: bank=a[15:11], row=a[10:2], lane=a[1:0].
// Port B always wins; port A is denied (a_gnt=0) on a same-bank collision.
// Read data returns one cycle after a granted read (rvalid).
module glb #(
  parameter NB = 27
) (
  input         clk,
  input         rst_n,
  input         a_req, a_we,
  input  [15:0] a_addr,
  input  [15:0] a_wdata,
  output        a_gnt,
  output        a_rvalid,
  output [15:0] a_rdata,
  input         b_req, b_we,
  input  [15:0] b_addr,
  input  [15:0] b_wdata,
  output        b_rvalid,
  output [15:0] b_rdata
);
  wire [4:0] a_bk = a_addr[15:11], b_bk = b_addr[15:11];
  assign a_gnt = a_req & ~(b_req & (a_bk == b_bk));
  wire [64*NB-1:0] rd;
  genvar k;
  generate
    for (k = 0; k < NB; k = k + 1) begin : g_bank
      wire sel_b = b_req & (b_bk == k);
      wire sel_a = a_gnt & (a_bk == k);
      wire        we   = sel_b ? b_we : a_we;
      wire [8:0]  row  = sel_b ? b_addr[10:2] : a_addr[10:2];
      wire [1:0]  lane = sel_b ? b_addr[1:0]  : a_addr[1:0];
      wire [15:0] wd   = sel_b ? b_wdata      : a_wdata;
      wire [63:0] mask = {{16{lane == 2'd3}}, {16{lane == 2'd2}}, {16{lane == 2'd1}}, {16{lane == 2'd0}}};
      fakeram45_512x64 u_bank (
        .clk(clk), .ce_in(sel_a | sel_b), .we_in(we), .addr_in(row),
        .wd_in({4{wd}}), .w_mask_in(mask), .rd_out(rd[64*k +: 64]));
    end
  endgenerate
  reg       a_rp, b_rp;
  reg [4:0] a_rbk, b_rbk;
  reg [1:0] a_rl, b_rl;
  always @(posedge clk) begin
    if (!rst_n) begin a_rp <= 1'b0; b_rp <= 1'b0; end
    else begin a_rp <= a_gnt & ~a_we; b_rp <= b_req & ~b_we; end
    a_rbk <= a_bk; a_rl <= a_addr[1:0];
    b_rbk <= b_bk; b_rl <= b_addr[1:0];
  end
  wire [63:0] a_word = rd[64*a_rbk +: 64];
  wire [63:0] b_word = rd[64*b_rbk +: 64];
  assign a_rvalid = a_rp;
  assign b_rvalid = b_rp;
  assign a_rdata  = a_word[16*a_rl +: 16];
  assign b_rdata  = b_word[16*b_rl +: 16];
endmodule
