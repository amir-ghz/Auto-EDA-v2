// Top-level controller (spec 4.7): command FSM and the layer pass loop
// for et < NET: for mg < NMG: for cg < NCG: pass.
module ctrl (
  input         clk,
  input         rst_n,
  input         cmd_load, cmd_run, cmd_read,
  input  [7:0]  net, nmg, ncg,
  input  [15:0] ifm_base, ps_base,
  input  [15:0] ifm_cg_str, ifm_et_str, ps_mg_str, ps_et_str,
  // sub-engine control
  output reg    dec_start,
  input         dec_busy,
  output reg    pass_start,          // PEs, filter loader, ifmap sender, psum writer
  output reg    prd_start,           // psum reader (cg > 0 only)
  output reg    first,               // head rows take zeros (cg == 0)
  output reg [15:0] ifm_pass_base,
  output reg [15:0] ps_pass_base,
  input         filt_busy, ifm_busy, prd_busy, pwr_busy,
  output reg    ro_start,
  input         ro_busy,
  output [1:0]  mode,                // 1 load, 2 run, 3 read (routes the input port)
  output        busy
);
  localparam IDLE = 3'd0, LOAD = 3'd1, PSTART = 3'd2, PWAIT = 3'd3, READ = 3'd4, SETTLE = 3'd5;
  reg [2:0] st, ret;
  reg [7:0] et, mg, cg;
  reg [15:0] ifm_et_base, ps_et_base;
  assign busy = (st != IDLE);
  assign mode = (st == LOAD) ? 2'd1 : (st == PSTART || st == PWAIT) ? 2'd2 :
                (st == READ) ? 2'd3 : 2'd0;
  wire pass_busy = filt_busy | ifm_busy | prd_busy | pwr_busy;
  always @(posedge clk) begin
    if (!rst_n) begin
      st <= IDLE; dec_start <= 1'b0; pass_start <= 1'b0; prd_start <= 1'b0; ro_start <= 1'b0;
      first <= 1'b1;
    end else begin
      dec_start <= 1'b0; pass_start <= 1'b0; prd_start <= 1'b0; ro_start <= 1'b0;
      case (st)
        IDLE: begin
          if (cmd_load) begin dec_start <= 1'b1; st <= SETTLE; ret <= LOAD; end
          else if (cmd_read) begin ro_start <= 1'b1; st <= SETTLE; ret <= READ; end
          else if (cmd_run) begin
            et <= 0; mg <= 0; cg <= 0;
            ifm_et_base <= ifm_base; ifm_pass_base <= ifm_base;
            ps_et_base <= ps_base;   ps_pass_base <= ps_base;
            st <= PSTART;
          end
        end
        SETTLE: st <= ret;                 // engines see start, raise busy
        LOAD: if (!dec_busy) st <= IDLE;
        READ: if (!ro_busy) st <= IDLE;
        PSTART: begin
          pass_start <= 1'b1;
          prd_start  <= (cg != 8'd0);
          first      <= (cg == 8'd0);
          st <= SETTLE; ret <= PWAIT;
        end
        PWAIT: if (!pass_busy) begin
          if (cg != ncg - 8'd1) begin
            cg <= cg + 8'd1; ifm_pass_base <= ifm_pass_base + ifm_cg_str; st <= PSTART;
          end else begin
            cg <= 0; ifm_pass_base <= ifm_et_base;
            if (mg != nmg - 8'd1) begin
              mg <= mg + 8'd1; ps_pass_base <= ps_pass_base + ps_mg_str; st <= PSTART;
            end else begin
              mg <= 0;
              if (et != net - 8'd1) begin
                et <= et + 8'd1;
                ifm_et_base <= ifm_et_base + ifm_et_str; ifm_pass_base <= ifm_et_base + ifm_et_str;
                ps_et_base  <= ps_et_base + ps_et_str;   ps_pass_base  <= ps_et_base + ps_et_str;
                st <= PSTART;
              end else st <= IDLE;
            end
          end
        end
        default: st <= IDLE;
      endcase
    end
  end
endmodule
