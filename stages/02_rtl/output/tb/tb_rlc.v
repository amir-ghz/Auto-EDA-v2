// RLC unit test: encoder words and decoder values vs model, random stalls both sides.
module tb_rlc;
  reg clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  reg [15:0] V [0:65535];  reg [63:0] WD [0:65535];  reg [63:0] H [0:1023];
  integer ns, nv, nw, seed, errs, s, vb, wb, ln, nwd, i, ei, di, ev, dv_n;
  // encoder
  reg e_v = 0, e_last = 0;  reg [15:0] e_d;  wire e_r, eo_v;  wire [63:0] eo_d;  reg eo_r = 0;
  rlc_enc enc (.clk(clk), .rst_n(rst_n), .in_valid(e_v), .in_data(e_d), .in_last(e_last),
    .in_ready(e_r), .out_valid(eo_v), .out_data(eo_d), .out_ready(eo_r));
  // decoder
  reg d_start = 0;  reg [15:0] d_cnt;  reg d_v = 0;  reg [63:0] d_d;  wire d_r, do_v, d_busy;
  wire [15:0] do_d;  reg do_r = 0;
  rlc_dec dec (.clk(clk), .rst_n(rst_n), .start(d_start), .count(d_cnt), .in_valid(d_v),
    .in_data(d_d), .in_ready(d_r), .out_valid(do_v), .out_data(do_d), .out_ready(do_r),
    .busy(d_busy));
  integer en_in, en_out, de_in, de_out;
  always @(posedge clk) begin
    if (e_v & e_r) en_in = en_in + 1;
    if (d_v & d_r) de_in = de_in + 1;
    if (eo_v & eo_r) begin
      if (eo_d !== WD[wb + en_out]) begin
        if (errs < 10) $display("ERROR stream %0d enc word %0d got %h exp %h", s, en_out, eo_d, WD[wb + en_out]);
        errs = errs + 1;
      end
      en_out = en_out + 1;
    end
    if (do_v & do_r) begin
      if (do_d !== V[vb + de_out]) begin
        if (errs < 10) $display("ERROR stream %0d dec val %0d got %h exp %h", s, de_out, do_d, V[vb + de_out]);
        errs = errs + 1;
      end
      de_out = de_out + 1;
    end
  end
  integer lim_v, lim_w;
  always @(negedge clk) begin
    e_v <= (en_in < lim_v) && ($random(seed) % 3 != 0);
    e_d <= V[vb + en_in];  e_last <= (en_in == lim_v - 1);
    d_v <= (de_in < lim_w) && ($random(seed) % 3 != 0);  d_d <= WD[wb + de_in];
    eo_r <= ($random(seed) % 3 != 0);  do_r <= ($random(seed) % 3 != 0);
  end
  integer tv, tw;
  initial begin
    seed = 11; errs = 0; lim_v = 0; lim_w = 0; vb = 0; wb = 0; tv = 0; tw = 0;
    en_in = 0; en_out = 0; de_in = 0; de_out = 0;
    if ($value$plusargs("NSTREAM=%d", ns)) ;
    $readmemh("work/sim/vec/rlc_hdr.hex", H);  $readmemh("work/sim/vec/rlc_vals.hex", V);
    $readmemh("work/sim/vec/rlc_words.hex", WD);
    repeat (3) @(negedge clk); rst_n = 1;
    for (s = 0; s < ns; s = s + 1) begin
      ln = H[s][63:32]; nwd = H[s][31:0];
      @(negedge clk);
      en_in = 0; en_out = 0; de_in = 0; de_out = 0;
      d_cnt = ln; d_start = 1; @(negedge clk); d_start = 0;
      lim_v = ln; lim_w = nwd;
      while (en_out < nwd || de_out < ln) @(negedge clk);
      lim_v = 0; lim_w = 0;
      repeat (3) @(negedge clk);
      if (d_busy || eo_v) begin $display("ERROR stream %0d codec not idle", s); errs = errs + 1; end
      vb = vb + ln; wb = wb + nwd; tv = tv + ln; tw = tw + nwd;
    end
    $display("RESULT tb_rlc streams=%0d values=%0d words=%0d errors=%0d %s", ns, tv, tw, errs, errs == 0 ? "PASS" : "FAIL");
    $finish;
  end
  initial begin #20000000; $display("RESULT tb_rlc TIMEOUT FAIL"); $finish; end
endmodule
