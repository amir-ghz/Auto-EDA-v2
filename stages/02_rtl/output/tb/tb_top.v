// System test (spec 6): full chip RTL against golden-model vectors, bit for bit.
//  plusargs: +VEC=<prefix> +NCFG +NLOAD +NRUN +NOUT +NPSUM +PSBASE +GATED +MACS +SEED

module tb_top;
  reg clk = 0, rst_n = 0;
  always #5 clk = ~clk;                    // 1 cycle = 10 time units
  reg cfg_we = 0; reg [11:0] cfg_addr = 0; reg [31:0] cfg_wdata = 0;
  reg in_valid = 0; reg [63:0] in_data = 0; wire in_ready;
  wire out_valid; wire [63:0] out_data; reg out_ready = 0; wire busy;
  eyeriss_top dut (.clk(clk), .rst_n(rst_n), .cfg_we(cfg_we), .cfg_addr(cfg_addr),
    .cfg_wdata(cfg_wdata), .in_valid(in_valid), .in_data(in_data), .in_ready(in_ready),
    .out_valid(out_valid), .out_data(out_data), .out_ready(out_ready), .busy(busy));

  // zero-gating / MAC-issue counters over all 168 PEs
  wire [167:0] gated_v, issue_v;
  genvar gr, gc;
  generate for (gr = 0; gr < 12; gr = gr + 1) begin : cr
    for (gc = 0; gc < 14; gc = gc + 1) begin : cc
      assign gated_v[gr*14+gc] = dut.u_arr.g_r[gr].g_c[gc].u_pe.mac_gated;
      assign issue_v[gr*14+gc] = dut.u_arr.g_r[gr].g_c[gc].u_pe.mac_issue;
    end
  end endgenerate
  integer gated_cnt = 0, issue_cnt = 0, k;
  always @(posedge clk) if (rst_n) begin
    for (k = 0; k < 168; k = k + 1) begin
      gated_cnt = gated_cnt + gated_v[k];
      issue_cnt = issue_cnt + issue_v[k];
    end
  end

  reg [43:0] cfgm [0:4095];
  reg [63:0] loadm [0:65535], runm [0:65535], outm [0:65535];
  reg [15:0] psm [0:65535];
  reg [1023:0] vec;
  integer ncfg, nload, nrun, nout, npsum, psbase, xgated, xmacs, seed, i, errs, nrecv;
  integer t0, t_load, t_run, t_read;

  task cfgw(input [11:0] a, input [31:0] d);
    begin
      @(negedge clk); cfg_we = 1; cfg_addr = a; cfg_wdata = d;
      @(negedge clk); cfg_we = 0;
    end
  endtask
  task wait_idle;
    begin
      repeat (4) @(negedge clk);
      while (busy) @(negedge clk);
    end
  endtask
  integer beat = 0, which_s = 0;
  always @(posedge clk) if (in_valid && in_ready) beat <= beat + 1;
  task stream(input integer which, input integer n);   // which: 0 load, 1 run
    begin
      @(negedge clk); beat = 0;
      while (beat < n) begin
        in_valid = ($random(seed) % 8) != 0;
        in_data  = which ? runm[beat] : loadm[beat];
        @(negedge clk);
      end
      in_valid = 0;
    end
  endtask

  // output collector with random back-pressure
  always @(negedge clk) out_ready <= ($random(seed) % 4) != 0;
  always @(posedge clk) if (out_valid && out_ready) begin
    if (nrecv >= nout) begin
      $display("ERROR extra output word %h", out_data); errs = errs + 1;
    end else if (out_data !== outm[nrecv]) begin
      if (errs < 10) $display("ERROR out word %0d: got %h exp %h", nrecv, out_data, outm[nrecv]);
      errs = errs + 1;
    end
    nrecv = nrecv + 1;
  end

  reg [15:0] gv;
  integer a, bk, row, ln, perr;
  initial begin
    if (!$value$plusargs("VEC=%s", vec)) begin $display("need +VEC"); $finish; end
  end
  initial begin
    errs = 0; nrecv = 0; seed = 1;
    if ($value$plusargs("VEC=%s", vec)) ;
    if ($value$plusargs("NCFG=%d", ncfg)) ; if ($value$plusargs("NLOAD=%d", nload)) ;
    if ($value$plusargs("NRUN=%d", nrun)) ; if ($value$plusargs("NOUT=%d", nout)) ;
    if ($value$plusargs("NPSUM=%d", npsum)) ; if ($value$plusargs("PSBASE=%d", psbase)) ;
    if ($value$plusargs("GATED=%d", xgated)) ; if ($value$plusargs("MACS=%d", xmacs)) ;
    if ($value$plusargs("SEED=%d", seed)) ;
    $readmemh({vec, "_cfg.hex"}, cfgm, 0, ncfg - 1);
    $readmemh({vec, "_load.hex"}, loadm, 0, nload - 1);
    $readmemh({vec, "_run.hex"}, runm, 0, nrun - 1);
    $readmemh({vec, "_out.hex"}, outm, 0, nout - 1);
    $readmemh({vec, "_psum.hex"}, psm, 0, npsum - 1);
    repeat (5) @(negedge clk); rst_n = 1; repeat (3) @(negedge clk);
    for (i = 0; i < ncfg; i = i + 1) cfgw(cfgm[i][43:32], cfgm[i][31:0]);
    t0 = $time;
    cfgw(12'h000, 1); stream(0, nload); wait_idle; t_load = ($time - t0) / 10;
    t0 = $time;
    cfgw(12'h000, 2); stream(1, nrun);  wait_idle; t_run = ($time - t0) / 10;
    t0 = $time;
    cfgw(12'h000, 3); wait_idle; repeat (10) @(negedge clk); t_read = ($time - t0) / 10;
    if (nrecv != nout) begin $display("ERROR got %0d output words, exp %0d", nrecv, nout); errs = errs + 1; end
    // psum region (pre-ReLU) vs conv_ref
    perr = 0;
    for (i = 0; i < npsum; i = i + 1) begin
      a = psbase + i; bk = a >> 11; row = (a >> 2) & 511; ln = a & 3;
      gv = glb_val(bk, row, ln);
      if (gv !== psm[i]) begin
        if (perr < 10) $display("ERROR psum %0d (addr %0d): got %h exp %h", i, a, gv, psm[i]);
        perr = perr + 1;
      end
    end
    errs = errs + perr;
    if (gated_cnt != xgated) begin $display("ERROR gated MACs %0d exp %0d", gated_cnt, xgated); errs = errs + 1; end
    if (issue_cnt != xmacs) begin $display("ERROR MAC issues %0d exp %0d", issue_cnt, xmacs); errs = errs + 1; end
    $display("RESULT %s out_words=%0d/%0d psum=%0d/%0d gated=%0d/%0d macs=%0d/%0d cycles load=%0d run=%0d read=%0d errors=%0d %s",
      vec, nrecv, nout, npsum - perr, npsum, gated_cnt, xgated, issue_cnt, xmacs,
      t_load, t_run, t_read, errs, errs == 0 ? "PASS" : "FAIL");
    $finish;
  end
  initial begin #20000000; $display("RESULT %s TIMEOUT FAIL", vec); $finish; end

  function [15:0] glb_val(input integer b, input integer r, input integer l);
    reg [63:0] w;
    begin
      case (b)
        0: w = dut.u_glb.g_bank[0].u_bank.mem[r];   1: w = dut.u_glb.g_bank[1].u_bank.mem[r];
        2: w = dut.u_glb.g_bank[2].u_bank.mem[r];   3: w = dut.u_glb.g_bank[3].u_bank.mem[r];
        4: w = dut.u_glb.g_bank[4].u_bank.mem[r];   5: w = dut.u_glb.g_bank[5].u_bank.mem[r];
        6: w = dut.u_glb.g_bank[6].u_bank.mem[r];   7: w = dut.u_glb.g_bank[7].u_bank.mem[r];
        8: w = dut.u_glb.g_bank[8].u_bank.mem[r];   9: w = dut.u_glb.g_bank[9].u_bank.mem[r];
        10: w = dut.u_glb.g_bank[10].u_bank.mem[r]; 11: w = dut.u_glb.g_bank[11].u_bank.mem[r];
        12: w = dut.u_glb.g_bank[12].u_bank.mem[r]; 13: w = dut.u_glb.g_bank[13].u_bank.mem[r];
        14: w = dut.u_glb.g_bank[14].u_bank.mem[r]; 15: w = dut.u_glb.g_bank[15].u_bank.mem[r];
        16: w = dut.u_glb.g_bank[16].u_bank.mem[r]; 17: w = dut.u_glb.g_bank[17].u_bank.mem[r];
        18: w = dut.u_glb.g_bank[18].u_bank.mem[r]; 19: w = dut.u_glb.g_bank[19].u_bank.mem[r];
        20: w = dut.u_glb.g_bank[20].u_bank.mem[r]; 21: w = dut.u_glb.g_bank[21].u_bank.mem[r];
        22: w = dut.u_glb.g_bank[22].u_bank.mem[r]; 23: w = dut.u_glb.g_bank[23].u_bank.mem[r];
        24: w = dut.u_glb.g_bank[24].u_bank.mem[r]; 25: w = dut.u_glb.g_bank[25].u_bank.mem[r];
        default: w = dut.u_glb.g_bank[26].u_bank.mem[r];
      endcase
      glb_val = w[16*l +: 16];
    end
  endfunction
  // progress monitor (+MON=<cycles>)
  integer mon = 0, cyc = 0;
  initial if ($value$plusargs("MON=%d", mon)) ;
  always @(posedge clk) begin
    cyc = cyc + 1;
    if (mon != 0 && cyc % mon == 0)
      $display("MON cyc=%0d st=%0d mode=%0d beat=%0d busy f/i/pr/pw=%b%b%b%b dec=%b ro=%b nrecv=%0d issues=%0d pe00.st=%0d pe00.x=%0d",
        cyc, dut.u_ctrl.st, dut.u_ctrl.mode, beat, dut.filt_busy, dut.ifm_busy, dut.prd_busy,
        dut.pwr_busy, dut.dec_busy, dut.ro_busy, nrecv, issue_cnt,
        dut.u_arr.g_r[0].g_c[0].u_pe.st, dut.u_arr.g_r[0].g_c[0].u_pe.x_cnt);
  end
  // optional trace of GLB port B (+TRACE=<n> lines)
  integer trn = 0, trmax = 0;
  initial if ($value$plusargs("TRACE=%d", trmax)) ;
  always @(posedge clk) if (trn < trmax) begin
    if (dut.pw_req) begin $display("TR %0d WR a=%0d d=%0d", cyc, dut.pw_addr, $signed(dut.pw_wd)); trn = trn + 1; end
    if (dut.pr_req && !dut.pw_req) begin $display("TR %0d RDREQ a=%0d j=%0d", cyc, dut.pr_addr, dut.u_pr.j); trn = trn + 1; end
    if (dut.pr_v && dut.pr_r) begin $display("TR %0d PSGIN col=%0d d=%0d", cyc, dut.pr_col, $signed(dut.pr_d)); trn = trn + 1; end
  end
endmodule
