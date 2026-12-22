// GIN unit test: random ID tables / enables, 3000 random tagged packets, random PE
// back-pressure. Each PE's received sequence must equal the model's multicast subsequence.
module tb_gin;
  reg clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  reg we_r = 0, we_c = 0;  reg [7:0] idx;  reg [5:0] wdat;  reg [167:0] en;
  reg iv = 0;  reg [3:0] irow;  reg [5:0] icol;  reg [15:0] idat;  wire ird;
  wire [167:0] pv;  wire [12*16-1:0] pd;  reg [167:0] pr;
  gin dut (.clk(clk), .rst_n(rst_n), .id_we_row(we_r), .id_we_col(we_c), .id_idx(idx),
    .id_wdata(wdat), .en(en), .in_valid(iv), .in_row(irow), .in_col(icol), .in_data(idat),
    .in_ready(ird), .pe_valid(pv), .pe_data(pd), .pe_ready(pr));
  reg [7:0] IDS [0:12+168+168-1];  reg [27:0] PK [0:65535];
  reg [31:0] OFF [0:168];  reg [15:0] EXP [0:200000];
  integer npk, nexp, seed, errs, i, k, sent, got [0:167], tot;
  always @(posedge clk) begin
    if (iv & ird) sent = sent + 1;
    for (k = 0; k < 168; k = k + 1) if (pv[k] & pr[k]) begin
      if (OFF[k] + got[k] >= OFF[k+1] || pd[16*(k/14) +: 16] !== EXP[OFF[k] + got[k]]) begin
        if (errs < 10) $display("ERROR pe %0d item %0d got %h exp %h", k, got[k], pd[16*(k/14) +: 16], EXP[OFF[k] + got[k]]);
        errs = errs + 1;
      end
      got[k] = got[k] + 1;
    end
    if (pv & ~pr) begin $display("ERROR valid to a non-ready PE (partial multicast)"); errs = errs + 1; end
  end
  always @(negedge clk) begin
    for (k = 0; k < 168; k = k + 1) pr[k] <= ($random(seed) % 5 != 0);
    iv <= (sent < npk) && ($random(seed) % 4 != 0);
    irow <= PK[sent][27:24]; icol <= PK[sent][21:16]; idat <= PK[sent][15:0];
  end
  initial begin
    seed = 5; errs = 0; sent = 0; npk = 0;
    for (k = 0; k < 168; k = k + 1) got[k] = 0;
    $readmemh("work/sim/vec/gin_ids.hex", IDS);  $readmemh("work/sim/vec/gin_pk.hex", PK);
    $readmemh("work/sim/vec/gin_off.hex", OFF);  $readmemh("work/sim/vec/gin_exp.hex", EXP);
    for (k = 0; k < 168; k = k + 1) en[k] = IDS[180 + k][0];
    repeat (3) @(negedge clk); rst_n = 1;
    for (i = 0; i < 12; i = i + 1) begin
      @(negedge clk); we_r = 1; idx = i; wdat = IDS[i];
    end
    @(negedge clk); we_r = 0;
    for (i = 0; i < 168; i = i + 1) begin
      @(negedge clk); we_c = 1; idx = i; wdat = IDS[12 + i];
    end
    @(negedge clk); we_c = 0;
    if ($value$plusargs("NPK=%d", npk)) ;
    while (sent < npk) @(negedge clk);
    repeat (50) @(negedge clk);
    tot = 0;
    for (k = 0; k < 168; k = k + 1) begin
      tot = tot + got[k];
      if (got[k] != OFF[k+1] - OFF[k]) begin
        if (errs < 20) $display("ERROR pe %0d received %0d exp %0d", k, got[k], OFF[k+1] - OFF[k]);
        errs = errs + 1;
      end
    end
    $display("RESULT tb_gin packets=%0d deliveries=%0d errors=%0d %s", npk, tot, errs, errs == 0 ? "PASS" : "FAIL");
    $finish;
  end
  initial begin #5000000; $display("RESULT tb_gin TIMEOUT FAIL"); $finish; end
endmodule
