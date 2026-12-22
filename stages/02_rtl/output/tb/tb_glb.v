// GLB unit test: concurrent random traffic on both ports incl. same-bank collisions.
// A denied port-A op is retried alone next cycle, so the model applies B then A.
module tb_glb;
  reg clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  reg a_req = 0, a_we = 0, b_req = 0, b_we = 0;  reg [15:0] a_addr, a_wd, b_addr, b_wd;
  wire a_gnt, a_rv, b_rv;  wire [15:0] a_rd, b_rd;
  glb dut (.clk(clk), .rst_n(rst_n), .a_req(a_req), .a_we(a_we), .a_addr(a_addr),
    .a_wdata(a_wd), .a_gnt(a_gnt), .a_rvalid(a_rv), .a_rdata(a_rd), .b_req(b_req),
    .b_we(b_we), .b_addr(b_addr), .b_wdata(b_wd), .b_rvalid(b_rv), .b_rdata(b_rd));
  reg [15:0] EXP [0:65535];
  integer fh, rc, nops, nexp, i, errs, ei, collisions;
  integer ar, aw, aa, ad, br, bw, ba, bd;
  reg b_first;
  // reads complete next cycle; check in issue order (B before A in the same cycle)
  always @(posedge clk) begin
    #1;
    if (b_rv) chk(b_rd);
    if (a_rv) chk(a_rd);
  end
  task chk(input [15:0] v);
    begin
      if (v !== EXP[ei]) begin
        if (errs < 10) $display("ERROR read %0d got %h exp %h", ei, v, EXP[ei]);
        errs = errs + 1;
      end
      ei = ei + 1;
    end
  endtask
  initial begin
    errs = 0; ei = 0; collisions = 0;
    if ($value$plusargs("NOPS=%d", nops)) ;
    if ($value$plusargs("NEXP=%d", nexp)) ;
    $readmemh("work/sim/vec/glb_exp.hex", EXP);
    fh = $fopen("work/sim/vec/glb_ops.hex", "r");
    repeat (3) @(negedge clk); rst_n = 1;
    for (i = 0; i < nops; i = i + 1) begin
      rc = $fscanf(fh, "%h %h %h %h %h %h %h %h\n", ar, aw, aa, ad, br, bw, ba, bd);
      @(negedge clk);
      a_req = ar; a_we = aw; a_addr = aa; a_wd = ad;
      b_req = br; b_we = bw; b_addr = ba; b_wd = bd;
      #1;
      if (a_req && !a_gnt) begin
        collisions = collisions + 1;
        @(negedge clk); b_req = 0;
        #1 if (!a_gnt) begin $display("ERROR A not granted alone"); errs = errs + 1; end
      end
    end
    @(negedge clk); a_req = 0; b_req = 0;
    repeat (3) @(negedge clk);
    if (ei != nexp) begin $display("ERROR checked %0d reads exp %0d", ei, nexp); errs = errs + 1; end
    $display("RESULT tb_glb ops=%0d reads=%0d collisions=%0d errors=%0d %s", nops, ei, collisions, errs, errs == 0 ? "PASS" : "FAIL");
    $finish;
  end
endmodule
