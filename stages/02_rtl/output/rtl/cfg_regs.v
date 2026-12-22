// Host configuration registers (spec 4.7). Word addresses; see spec register map.
module cfg_regs (
  input             clk,
  input             rst_n,
  input             cfg_we,
  input      [11:0] cfg_addr,
  input      [31:0] cfg_wdata,
  output reg        cmd_load, cmd_run, cmd_read,   // one-cycle pulses
  output reg [15:0] n_load, ifm_base, ps_base, n_out,
  output reg [3:0]  sq, uq,
  output reg [4:0]  p,
  output reg [7:0]  nf,
  output reg [9:0]  f,
  output reg [3:0]  sh,
  output reg        relu,
  output reg [3:0]  rows_act, cols_act, nk, q,
  output reg [5:0]  ny,
  output reg [9:0]  wu,
  output reg [7:0]  net, nmg, ncg,
  output reg [15:0] w_str, hw, ifm_cg_str, ifm_et_str, ps_m_str, ps_mg_str, ps_et_str,
  output reg [15:0] filt_n, ifm_k_str,
  // ID table writes to the three GINs
  output     [2:0]  id_we_row,
  output     [2:0]  id_we_col,
  output     [7:0]  id_idx,
  output     [5:0]  id_wdata
);
  wire is_row = cfg_we & (cfg_addr[11:6] == 6'b001000);          // 0x200-0x23F
  wire is_col = cfg_we & (cfg_addr[11:10] == 2'b01);             // 0x400-0x7FF
  wire [1:0] rg = cfg_addr[5:4];
  wire [1:0] cg = cfg_addr[9:8];
  assign id_we_row = {is_row & (rg == 2'd2), is_row & (rg == 2'd1), is_row & (rg == 2'd0)};
  assign id_we_col = {is_col & (cg == 2'd2), is_col & (cg == 2'd1), is_col & (cg == 2'd0)};
  assign id_idx    = is_row ? {4'd0, cfg_addr[3:0]} : cfg_addr[7:0];
  assign id_wdata  = cfg_wdata[5:0];
  wire [31:0] d = cfg_wdata;
  always @(posedge clk) begin
    if (!rst_n) begin
      cmd_load <= 1'b0; cmd_run <= 1'b0; cmd_read <= 1'b0;
    end else begin
      cmd_load <= cfg_we & (cfg_addr == 12'h000) & (d[1:0] == 2'd1);
      cmd_run  <= cfg_we & (cfg_addr == 12'h000) & (d[1:0] == 2'd2);
      cmd_read <= cfg_we & (cfg_addr == 12'h000) & (d[1:0] == 2'd3);
    end
    if (cfg_we) case (cfg_addr)
      12'h001: n_load   <= d[15:0];
      12'h002: ifm_base <= d[15:0];
      12'h003: ps_base  <= d[15:0];
      12'h004: n_out    <= d[15:0];
      12'h005: begin sq <= d[3:0]; uq <= d[7:4]; p <= d[12:8]; nf <= d[20:13]; end
      12'h006: begin f <= d[9:0]; sh <= d[13:10]; relu <= d[14]; end
      12'h007: begin rows_act <= d[3:0]; cols_act <= d[7:4]; nk <= d[11:8]; q <= d[15:12]; end
      12'h008: begin ny <= d[5:0]; wu <= d[15:6]; end
      12'h009: begin net <= d[7:0]; nmg <= d[15:8]; ncg <= d[23:16]; end
      12'h00A: w_str      <= d[15:0];
      12'h00B: hw         <= d[15:0];
      12'h00C: ifm_cg_str <= d[15:0];
      12'h00D: ifm_et_str <= d[15:0];
      12'h00E: ps_m_str   <= d[15:0];
      12'h00F: ps_mg_str  <= d[15:0];
      12'h010: ps_et_str  <= d[15:0];
      12'h011: filt_n     <= d[15:0];
      12'h012: ifm_k_str  <= d[15:0];
      default: ;
    endcase
  end
endmodule
