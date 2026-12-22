// Eyeriss-45 processing element (spec 4.1). Row-stationary 1-D primitive:
// p filters x q channels, filter row of S taps, F outputs, stride U.
//   filter spad 224x16 : fakeram45_256x16 (SRAM)
//   ifmap  spad  12x16 : flops, ring buffer
//   psum   spad  24x16 : flops, accumulators
// Pipeline: ISSUE (ifmap ring read, SRAM read) -> MUL (product reg) -> ACC (shift, add).
// The pin FIFO is flushed at start: a first-pass zero source may have pre-filled it.
// Zero gating: a zero ifmap value disables the SRAM read, the operand/product register
// loads and the accumulator write. Cycle count is unchanged (data gating, as in Eyeriss).
module pe (
  input         clk,
  input         rst_n,
  input         start,
  input         en,
  input  [3:0]  cfg_sq,   // S*q   (1..12)
  input  [3:0]  cfg_uq,   // U*q   (1..12), <= S*q
  input  [4:0]  cfg_p,    // p     (1..24)
  input  [7:0]  cfg_nf,   // S*q*p (1..224)
  input  [9:0]  cfg_f,    // outputs F (1..1023)
  input  [3:0]  cfg_sh,   // product shift
  input         filt_valid,
  input  [15:0] filt_data,
  output        filt_ready,
  input         ifm_valid,
  input  [15:0] ifm_data,
  output        ifm_ready,
  input         pin_valid,
  input  [15:0] pin_data,
  output        pin_ready,
  output        pout_valid,
  output [15:0] pout_data,
  input         pout_ready,
  output        busy
);
  // ------------------------------------------------------------ I/O FIFOs
  wire        ff_v, if_v, pi_v, po_in_rdy;
  wire [15:0] ff_d, if_d, pi_d;
  wire        ff_pop, if_pop, pi_pop, po_push;
  wire [15:0] po_d;
  eyr_fifo #(.W(16), .AW(1)) u_ffifo (.clk(clk), .rst_n(rst_n), .clr(1'b0),
    .in_valid(filt_valid), .in_data(filt_data), .in_ready(filt_ready),
    .out_valid(ff_v), .out_data(ff_d), .out_ready(ff_pop));
  eyr_fifo #(.W(16), .AW(2)) u_ififo (.clk(clk), .rst_n(rst_n), .clr(1'b0),
    .in_valid(ifm_valid), .in_data(ifm_data), .in_ready(ifm_ready),
    .out_valid(if_v), .out_data(if_d), .out_ready(if_pop));
  eyr_fifo #(.W(16), .AW(2)) u_pififo (.clk(clk), .rst_n(rst_n), .clr(start & en),
    .in_valid(pin_valid), .in_data(pin_data), .in_ready(pin_ready),
    .out_valid(pi_v), .out_data(pi_d), .out_ready(pi_pop));
  eyr_fifo #(.W(16), .AW(2)) u_pofifo (.clk(clk), .rst_n(rst_n), .clr(1'b0),
    .in_valid(po_push), .in_data(po_d), .in_ready(po_in_rdy),
    .out_valid(pout_valid), .out_data(pout_data), .out_ready(pout_ready));

  // ------------------------------------------------------------ state
  localparam S_IDLE = 3'd0, S_LOAD = 3'd1, S_WAIT = 3'd2, S_MAC = 3'd3,
             S_DRAIN = 3'd4, S_OUT = 3'd5;
  reg [2:0] st;
  reg [7:0] ld_cnt;          // filter load address
  reg [9:0] x_cnt;           // output index
  reg [3:0] k_cnt;           // window index 0..sq-1
  reg [4:0] m_cnt;           // filter index 0..p-1 (MAC and OUT)
  reg [7:0] faddr;           // filter address k*p+m
  reg [3:0] ridx;            // ring read index (base+k) mod sq
  assign busy = (st != S_IDLE);

  // ------------------------------------------------------------ ifmap ring
  reg [15:0] ring [0:11];
  reg [3:0]  r_cnt, r_wp, r_base;
  wire ring_push = if_v & (r_cnt < cfg_sq) & (st != S_IDLE);
  assign if_pop = ring_push;
  wire mac_issue = (st == S_MAC);
  wire last_issue = mac_issue & (k_cnt == cfg_sq - 4'd1) & (m_cnt == cfg_p - 5'd1);
  wire [4:0] base_sum = {1'b0, r_base} + {1'b0, cfg_uq};
  wire [3:0] base_nxt = (base_sum >= {1'b0, cfg_sq}) ? (base_sum[3:0] - cfg_sq) : base_sum[3:0];

  always @(posedge clk) begin
    if (!rst_n || (start && en)) begin
      r_cnt <= 4'd0; r_wp <= 4'd0; r_base <= 4'd0;
    end else begin
      if (ring_push) r_wp <= (r_wp == cfg_sq - 4'd1) ? 4'd0 : r_wp + 4'd1;
      // push and drop never coincide: push needs r_cnt < sq, drop happens with r_cnt == sq
      if (last_issue) begin
        r_cnt  <= r_cnt - cfg_uq;
        r_base <= base_nxt;
      end else if (ring_push) begin
        r_cnt <= r_cnt + 4'd1;
      end
    end
  end
  always @(posedge clk) if (ring_push) ring[r_wp] <= if_d;

  // ------------------------------------------------------------ filter SRAM
  wire [15:0] a_val  = ring[ridx];
  wire        a_nz   = (a_val != 16'd0);
  wire        ld_we  = (st == S_LOAD) & ff_v;
  assign ff_pop = ld_we;
  wire        sram_ce   = ld_we | (mac_issue & a_nz);
  wire [7:0]  sram_addr = ld_we ? ld_cnt : faddr;
  wire [15:0] sram_rd;
  fakeram45_256x16 u_fspad (
    .clk(clk), .ce_in(sram_ce), .we_in(ld_we), .addr_in(sram_addr),
    .wd_in(ff_d), .w_mask_in(16'hFFFF), .rd_out(sram_rd));

  // zero-gating observability (simulation counters read this)
  wire mac_gated = mac_issue & ~a_nz;

  // ------------------------------------------------------------ MAC pipeline
  reg        s1_v, s1_nz;  reg [4:0] s1_m;  reg signed [15:0] s1_a;
  reg        s2_v, s2_nz;  reg [4:0] s2_m;  reg signed [31:0] s2_prod;
  always @(posedge clk) begin
    if (!rst_n) begin
      s1_v <= 1'b0; s2_v <= 1'b0; s1_nz <= 1'b0; s2_nz <= 1'b0;
    end else begin
      s1_v <= mac_issue; s1_nz <= mac_issue & a_nz; s1_m <= m_cnt;
      s2_v <= s1_v;      s2_nz <= s1_nz;            s2_m <= s1_m;
    end
  end
  always @(posedge clk) begin
    if (mac_issue & a_nz) s1_a <= a_val;                       // operand isolation
    if (s1_nz)            s2_prod <= s1_a * $signed(sram_rd);  // multiplier only on nz
  end
  wire signed [31:0] prod_sh = s2_prod >>> cfg_sh;
  wire        [15:0] p16     = prod_sh[15:0];

  // ------------------------------------------------------------ psum spad (accumulators)
  reg [15:0] acc [0:23];
  wire       out_fire = (st == S_OUT) & pi_v & po_in_rdy;
  wire [4:0] acc_idx  = (st == S_OUT) ? m_cnt : s2_m;
  wire [15:0] acc_rd  = acc[acc_idx];
  assign po_push = out_fire;
  assign pi_pop  = out_fire;
  assign po_d    = acc_rd + pi_d;
  integer i;
  always @(posedge clk) begin
    if (start && en) begin
      for (i = 0; i < 24; i = i + 1) acc[i] <= 16'd0;
    end else if (out_fire) begin
      acc[acc_idx] <= 16'd0;
    end else if (s2_nz) begin
      acc[acc_idx] <= acc_rd + p16;
    end
  end

  // ------------------------------------------------------------ control FSM
  wire last_out = out_fire & (m_cnt == cfg_p - 5'd1);
  always @(posedge clk) begin
    if (!rst_n) begin
      st <= S_IDLE; ld_cnt <= 8'd0; x_cnt <= 10'd0; k_cnt <= 4'd0; m_cnt <= 5'd0;
      faddr <= 8'd0; ridx <= 4'd0;
    end else if (start && en) begin
      st <= S_LOAD; ld_cnt <= 8'd0; x_cnt <= 10'd0;
    end else begin
      case (st)
        S_LOAD: if (ld_we) begin
          ld_cnt <= ld_cnt + 8'd1;
          if (ld_cnt == cfg_nf - 8'd1) st <= S_WAIT;
        end
        S_WAIT: if (r_cnt == cfg_sq) begin
          st <= S_MAC; k_cnt <= 4'd0; m_cnt <= 5'd0; faddr <= 8'd0; ridx <= r_base;
        end
        S_MAC: begin
          faddr <= faddr + 8'd1;
          if (m_cnt == cfg_p - 5'd1) begin
            m_cnt <= 5'd0;
            k_cnt <= k_cnt + 4'd1;
            ridx  <= (ridx == cfg_sq - 4'd1) ? 4'd0 : ridx + 4'd1;
            if (k_cnt == cfg_sq - 4'd1) st <= S_DRAIN;
          end else begin
            m_cnt <= m_cnt + 5'd1;
          end
        end
        S_DRAIN: if (!s1_v && !s2_v) begin st <= S_OUT; m_cnt <= 5'd0; end
        S_OUT: if (out_fire) begin
          m_cnt <= m_cnt + 5'd1;
          if (last_out) begin
            x_cnt <= x_cnt + 10'd1;
            st    <= (x_cnt == cfg_f - 10'd1) ? S_IDLE : S_WAIT;
          end
        end
        default: st <= S_IDLE;
      endcase
    end
  end
endmodule
