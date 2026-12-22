// Global input network (spec 4.2): Y-bus -> 12 X-buses -> 14 PEs per row.
// Multicast by (row ID, col ID) tags. A packet is delivered to all matching
// destinations in the same cycle, and only when all of them are ready.
// ID registers (row_id 4b x 12, col_id 6b x 168) are written through id_we.
module gin #(
  parameter ROWS = 12,
  parameter COLS = 14
) (
  input                       clk,
  input                       rst_n,
  // configuration
  input                       id_we_row,
  input                       id_we_col,
  input  [7:0]                id_idx,       // row (0..11) or PE index r*14+j
  input  [5:0]                id_wdata,
  input  [ROWS*COLS-1:0]      en,           // active PE mask
  // from controller
  input                       in_valid,
  input  [3:0]                in_row,
  input  [5:0]                in_col,
  input  [15:0]               in_data,
  output                      in_ready,
  // to PEs: one data bus per row
  output [ROWS*COLS-1:0]      pe_valid,
  output [ROWS*16-1:0]        pe_data,
  input  [ROWS*COLS-1:0]      pe_ready
);
  reg [3:0] row_id [0:ROWS-1];
  reg [5:0] col_id [0:ROWS*COLS-1];
  integer n;
  always @(posedge clk) begin
    if (!rst_n) begin
      for (n = 0; n < ROWS; n = n + 1) row_id[n] <= 4'hF;
      for (n = 0; n < ROWS*COLS; n = n + 1) col_id[n] <= 6'h3F;
    end else begin
      if (id_we_row) row_id[id_idx[3:0]] <= id_wdata[3:0];
      if (id_we_col) col_id[id_idx] <= id_wdata;
    end
  end

  // ---------------- Y-bus
  wire [ROWS-1:0] y_hit, xf_rdy;
  genvar r, j;
  generate
    for (r = 0; r < ROWS; r = r + 1) begin : g_y
      assign y_hit[r] = (in_row == row_id[r]);
    end
  endgenerate
  assign in_ready = &(~y_hit | xf_rdy);
  wire y_fire = in_valid & in_ready;

  // ---------------- X-buses
  generate
    for (r = 0; r < ROWS; r = r + 1) begin : g_x
      wire        xv;
      wire [21:0] xd;
      wire        xpop;
      eyr_fifo #(.W(22), .AW(1)) u_xf (.clk(clk), .rst_n(rst_n), .clr(1'b0),
        .in_valid(y_fire & y_hit[r]), .in_data({in_col, in_data}), .in_ready(xf_rdy[r]),
        .out_valid(xv), .out_data(xd), .out_ready(xpop));
      wire [COLS-1:0] hit, ok;
      for (j = 0; j < COLS; j = j + 1) begin : g_pe
        assign hit[j] = en[r*COLS+j] & (xd[21:16] == col_id[r*COLS+j]);
        assign ok[j]  = ~hit[j] | pe_ready[r*COLS+j];
      end
      wire all_rdy = &ok;
      assign xpop = xv & all_rdy;
      for (j = 0; j < COLS; j = j + 1) begin : g_v
        assign pe_valid[r*COLS+j] = xv & all_rdy & hit[j];
      end
      assign pe_data[r*16 +: 16] = xd[15:0];
    end
  endgenerate
endmodule
