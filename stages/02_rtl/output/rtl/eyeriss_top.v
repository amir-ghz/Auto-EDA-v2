// Eyeriss-45 chip top (spec 1, 4.7).
module eyeriss_top (
  input         clk,
  input         rst_n,
  input         cfg_we,
  input  [11:0] cfg_addr,
  input  [31:0] cfg_wdata,
  input         in_valid,
  input  [63:0] in_data,
  output        in_ready,
  output        out_valid,
  output [63:0] out_data,
  input         out_ready,
  output        busy
);
  localparam ROWS = 12, COLS = 14, NPE = ROWS * COLS;
  // reset is registered once at the top; everything below uses synchronous reset
  reg rst_q;
  always @(posedge clk) rst_q <= rst_n;

  // ---------------- configuration
  wire cmd_load, cmd_run, cmd_read, relu;
  wire [15:0] n_load, ifm_base, ps_base, n_out, w_str, hw, ifm_cg_str, ifm_et_str;
  wire [15:0] ps_m_str, ps_mg_str, ps_et_str, filt_n, ifm_k_str;
  wire [3:0] sq, uq, sh, rows_act, cols_act, nk, q;
  wire [4:0] p;  wire [7:0] nf, net, nmg, ncg;  wire [9:0] f, wu;  wire [5:0] ny;
  wire [2:0] id_we_row, id_we_col;  wire [7:0] id_idx;  wire [5:0] id_wdata;
  cfg_regs u_cfg (.clk(clk), .rst_n(rst_q), .cfg_we(cfg_we), .cfg_addr(cfg_addr),
    .cfg_wdata(cfg_wdata), .cmd_load(cmd_load), .cmd_run(cmd_run), .cmd_read(cmd_read),
    .n_load(n_load), .ifm_base(ifm_base), .ps_base(ps_base), .n_out(n_out),
    .sq(sq), .uq(uq), .p(p), .nf(nf), .f(f), .sh(sh), .relu(relu),
    .rows_act(rows_act), .cols_act(cols_act), .nk(nk), .q(q), .ny(ny), .wu(wu),
    .net(net), .nmg(nmg), .ncg(ncg), .w_str(w_str), .hw(hw), .ifm_cg_str(ifm_cg_str),
    .ifm_et_str(ifm_et_str), .ps_m_str(ps_m_str), .ps_mg_str(ps_mg_str),
    .ps_et_str(ps_et_str), .filt_n(filt_n), .ifm_k_str(ifm_k_str),
    .id_we_row(id_we_row), .id_we_col(id_we_col), .id_idx(id_idx), .id_wdata(id_wdata));

  // ---------------- controller
  wire dec_start, dec_busy, pass_start, prd_start, first, ro_start, ro_busy;
  wire filt_busy, ifm_busy, prd_busy, pwr_busy;
  wire [15:0] ifm_pass_base, ps_pass_base;
  wire [1:0] mode;
  ctrl u_ctrl (.clk(clk), .rst_n(rst_q), .cmd_load(cmd_load), .cmd_run(cmd_run),
    .cmd_read(cmd_read), .net(net), .nmg(nmg), .ncg(ncg), .ifm_base(ifm_base),
    .ps_base(ps_base), .ifm_cg_str(ifm_cg_str), .ifm_et_str(ifm_et_str),
    .ps_mg_str(ps_mg_str), .ps_et_str(ps_et_str), .dec_start(dec_start), .dec_busy(dec_busy),
    .pass_start(pass_start), .prd_start(prd_start), .first(first),
    .ifm_pass_base(ifm_pass_base), .ps_pass_base(ps_pass_base), .filt_busy(filt_busy),
    .ifm_busy(ifm_busy), .prd_busy(prd_busy), .pwr_busy(pwr_busy), .ro_start(ro_start),
    .ro_busy(ro_busy), .mode(mode), .busy(busy));

  // ---------------- input port: RLC decoder (load) or filter loader (run)
  wire dec_in_rdy, filt_in_rdy;
  assign in_ready = (mode == 2'd1) ? dec_in_rdy : (mode == 2'd2) ? filt_in_rdy : 1'b0;
  wire dv; wire [15:0] dd; wire dec_out_rdy;
  rlc_dec u_dec (.clk(clk), .rst_n(rst_q), .start(dec_start), .count(n_load),
    .in_valid(in_valid & (mode == 2'd1)), .in_data(in_data), .in_ready(dec_in_rdy),
    .out_valid(dv), .out_data(dd), .out_ready(dec_out_rdy), .busy(dec_busy));
  reg [15:0] ld_addr;
  always @(posedge clk) begin
    if (dec_start) ld_addr <= ifm_base;
    else if (dv & dec_out_rdy) ld_addr <= ld_addr + 16'd1;
  end

  // ---------------- GLB
  wire a_req, a_we, a_gnt, a_rv, b_req, b_we, b_rv;
  wire [15:0] a_addr, a_wd, a_rd, b_addr, b_wd, b_rd;
  wire is_req; wire [15:0] is_addr;
  assign a_req  = (mode == 2'd1) ? dv : is_req;
  assign a_we   = (mode == 2'd1);
  assign a_addr = (mode == 2'd1) ? ld_addr : is_addr;
  assign a_wd   = dd;
  assign dec_out_rdy = (mode == 2'd1) & a_gnt;
  wire pw_req, pr_req, ro_req;  wire [15:0] pw_addr, pw_wd, pr_addr, ro_addr;
  assign b_req  = pw_req | pr_req | ro_req;
  assign b_we   = pw_req;
  assign b_addr = pw_req ? pw_addr : pr_req ? pr_addr : ro_addr;
  assign b_wd   = pw_wd;
  glb u_glb (.clk(clk), .rst_n(rst_q),
    .a_req(a_req), .a_we(a_we), .a_addr(a_addr), .a_wdata(a_wd), .a_gnt(a_gnt),
    .a_rvalid(a_rv), .a_rdata(a_rd),
    .b_req(b_req), .b_we(b_we), .b_addr(b_addr), .b_wdata(b_wd),
    .b_rvalid(b_rv), .b_rdata(b_rd));

  // ---------------- engines
  wire fl_v, fl_r;  wire [3:0] fl_row;  wire [15:0] fl_d;
  filt_loader u_fl (.clk(clk), .rst_n(rst_q), .start(pass_start), .total(filt_n), .nf(nf),
    .in_valid(in_valid & (mode == 2'd2)), .in_data(in_data), .in_ready(filt_in_rdy),
    .out_valid(fl_v), .out_row(fl_row), .out_data(fl_d), .out_ready(fl_r), .busy(filt_busy));

  wire is_v, is_r;  wire [3:0] is_row;  wire [5:0] is_col;  wire [15:0] is_d;
  ifm_sender u_is (.clk(clk), .rst_n(rst_q), .start(pass_start), .base(ifm_pass_base),
    .wu(wu), .nk(nk), .ny(ny), .q(q), .w_str(w_str), .hw(hw), .k_str(ifm_k_str),
    .req(is_req), .addr(is_addr), .gnt(a_gnt & (mode == 2'd2)), .rvalid(a_rv & (mode == 2'd2)),
    .rdata(a_rd), .out_valid(is_v), .out_row(is_row), .out_col(is_col), .out_data(is_d),
    .out_ready(is_r), .busy(ifm_busy));

  wire pr_v, pr_r;  wire [3:0] pr_row;  wire [5:0] pr_col;  wire [15:0] pr_d;
  wire pr_gnt = ~pw_req;
  psum_rd u_pr (.clk(clk), .rst_n(rst_q), .start(prd_start), .base(ps_pass_base), .f(f),
    .ncol(cols_act), .p(p), .m_str(ps_m_str), .head(rows_act - 4'd1),
    .req(pr_req), .addr(pr_addr), .gnt(pr_gnt), .rvalid(b_rv & (mode == 2'd2)), .rdata(b_rd),
    .out_valid(pr_v), .out_row(pr_row), .out_col(pr_col), .out_data(pr_d), .out_ready(pr_r),
    .busy(prd_busy));

  wire [3:0] gon_sel;  wire go_v, go_r;  wire [15:0] go_d;
  psum_wr u_pw (.clk(clk), .rst_n(rst_q), .start(pass_start), .base(ps_pass_base), .f(f),
    .ncol(cols_act), .p(p), .m_str(ps_m_str), .gon_sel(gon_sel),
    .in_valid(go_v), .in_data(go_d), .in_ready(go_r),
    .req(pw_req), .addr(pw_addr), .wdata(pw_wd), .busy(pwr_busy));

  readout u_ro (.clk(clk), .rst_n(rst_q), .start(ro_start), .base(ps_base), .n(n_out),
    .relu(relu), .req(ro_req), .addr(ro_addr), .gnt(1'b1), .rvalid(b_rv & (mode == 2'd3)),
    .rdata(b_rd), .out_valid(out_valid), .out_data(out_data), .out_ready(out_ready),
    .busy(ro_busy));

  // ---------------- networks and PE array
  wire [NPE-1:0] en, fv, fr, iv, ir, sv, sr;
  wire [ROWS*16-1:0] fd, id, sd;
  wire [COLS-1:0] gv, gr;  wire [COLS*16-1:0] gd;
  gin u_gin_f (.clk(clk), .rst_n(rst_q), .id_we_row(id_we_row[0]), .id_we_col(id_we_col[0]),
    .id_idx(id_idx), .id_wdata(id_wdata), .en(en),
    .in_valid(fl_v), .in_row(fl_row), .in_col(6'd0), .in_data(fl_d), .in_ready(fl_r),
    .pe_valid(fv), .pe_data(fd), .pe_ready(fr));
  gin u_gin_i (.clk(clk), .rst_n(rst_q), .id_we_row(id_we_row[1]), .id_we_col(id_we_col[1]),
    .id_idx(id_idx), .id_wdata(id_wdata), .en(en),
    .in_valid(is_v), .in_row(is_row), .in_col(is_col), .in_data(is_d), .in_ready(is_r),
    .pe_valid(iv), .pe_data(id), .pe_ready(ir));
  gin u_gin_p (.clk(clk), .rst_n(rst_q), .id_we_row(id_we_row[2]), .id_we_col(id_we_col[2]),
    .id_idx(id_idx), .id_wdata(id_wdata), .en(en),
    .in_valid(pr_v), .in_row(pr_row), .in_col(pr_col), .in_data(pr_d), .in_ready(pr_r),
    .pe_valid(sv), .pe_data(sd), .pe_ready(sr));
  gon u_gon (.sel(gon_sel), .pout_valid(gv), .pout_data(gd), .pout_ready(gr),
    .out_valid(go_v), .out_data(go_d), .out_ready(go_r));
  pe_array u_arr (.clk(clk), .rst_n(rst_q), .start(pass_start), .rows_act(rows_act),
    .cols_act(cols_act), .first(first), .cfg_sq(sq), .cfg_uq(uq), .cfg_p(p), .cfg_nf(nf),
    .cfg_f(f), .cfg_sh(sh), .en(en), .fv(fv), .fd(fd), .fr(fr), .iv(iv), .id(id), .ir(ir),
    .sv(sv), .sd(sd), .sr(sr), .gv(gv), .gd(gd), .gr(gr), .busy());
endmodule
