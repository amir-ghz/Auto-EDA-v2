// PE unit test: random configs, inputs with random gaps, pout with random back-pressure.
// Compares every psum output and the zero-gated MAC count with model/pe_model.
module tb_pe;
  reg clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  reg start = 0;
  reg [3:0] sq, uq, sh;  reg [4:0] p;  reg [7:0] nf;  reg [9:0] f;
  reg fv = 0, iv = 0, piv = 0, por = 0;
  reg [15:0] fd, idt, pid;
  wire fr, ir, pir, pov, busy;  wire [15:0] pod;
  pe dut (.clk(clk), .rst_n(rst_n), .start(start), .en(1'b1), .cfg_sq(sq), .cfg_uq(uq),
    .cfg_p(p), .cfg_nf(nf), .cfg_f(f), .cfg_sh(sh),
    .filt_valid(fv), .filt_data(fd), .filt_ready(fr),
    .ifm_valid(iv), .ifm_data(idt), .ifm_ready(ir),
    .pin_valid(piv), .pin_data(pid), .pin_ready(pir),
    .pout_valid(pov), .pout_data(pod), .pout_ready(por), .busy(busy));
  reg [15:0] FL [0:65535], IM [0:65535], PI [0:65535], PO [0:65535];
  integer ncase, c, seed, errs, tot, fd_h, rc;
  integer a_sq, a_uq, a_p, a_nf, a_f, a_sh, a_ni, a_no, a_g, a_z;
  integer h_nf, h_ni, h_no, fo, io, po, oo, nfi, nii, npi, noi, gated, total_outs;
  always @(posedge clk) if (dut.mac_gated) gated = gated + 1;
  // drivers: index counters advance on handshake
  always @(posedge clk) begin
    if (fv & fr) nfi = nfi + 1;
    if (iv & ir) nii = nii + 1;
    if (piv & pir) npi = npi + 1;
    if (pov & por) begin
      if (pod !== PO[oo + noi]) begin
        if (errs < 10) $display("ERROR case %0d out %0d: got %h exp %h", c, noi, pod, PO[oo + noi]);
        errs = errs + 1;
      end
      noi = noi + 1;
    end
  end
  always @(negedge clk) begin
    fv  <= (nfi < a_nf) && ($random(seed) % 4 != 0);  fd  <= FL[fo + nfi];
    iv  <= (nii < a_ni) && ($random(seed) % 3 != 0);  idt <= IM[io + nii];
    piv <= (npi < a_no) && ($random(seed) % 3 != 0);  pid <= PI[po + npi];
    por <= ($random(seed) % 3 != 0);
  end
  initial begin
    seed = 7; errs = 0; total_outs = 0;
    a_nf = 0; a_ni = 0; a_no = 0; nfi = 0; nii = 0; npi = 0; noi = 0;
    if ($value$plusargs("NCASE=%d", ncase)) ;
    $readmemh("work/sim/vec/pe_filt.hex", FL); $readmemh("work/sim/vec/pe_ifm.hex", IM);
    $readmemh("work/sim/vec/pe_pin.hex", PI);  $readmemh("work/sim/vec/pe_pout.hex", PO);
    fd_h = $fopen("work/sim/vec/pe_hdr.txt", "r");
    fo = 0; io = 0; po = 0; oo = 0;
    repeat (3) @(negedge clk); rst_n = 1;
    for (c = 0; c < ncase; c = c + 1) begin
      rc = $fscanf(fd_h, "%h %h %h %h %h %h %h %h %h %h\n", a_sq, a_uq, a_p, h_nf, a_f, a_sh, h_ni, h_no, a_g, a_z);
      @(negedge clk);
      sq = a_sq; uq = a_uq; p = a_p; nf = h_nf; f = a_f; sh = a_sh;
      a_nf = 0; a_ni = 0; a_no = 0;            // hold drivers until start
      nfi = 0; nii = 0; npi = 0; noi = 0; gated = 0;
      start = 1; @(negedge clk); start = 0;
      a_nf = h_nf; a_ni = h_ni; a_no = h_no;
      while (noi < a_no) @(negedge clk);
      repeat (4) @(negedge clk);
      if (busy) begin $display("ERROR case %0d PE still busy", c); errs = errs + 1; end
      if (gated != a_g) begin $display("ERROR case %0d gated %0d exp %0d", c, gated, a_g); errs = errs + 1; end
      total_outs = total_outs + noi;
      fo = fo + nf; io = io + a_ni; po = po + a_no; oo = oo + a_no;
    end
    $display("RESULT tb_pe cases=%0d outputs=%0d errors=%0d %s", ncase, total_outs, errs, errs == 0 ? "PASS" : "FAIL");
    $finish;
  end
  initial begin #50000000; $display("RESULT tb_pe TIMEOUT FAIL"); $finish; end
endmodule
