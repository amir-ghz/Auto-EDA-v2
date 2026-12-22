// Psum reader (spec 4.7 step 4): reads P[mg*p+m][et*Et+j][x] from GLB port B in the order
// for x < F: for j < COLS_ACT: for m < P, tags (row = ROWS_ACT-1, col = j) for the psum GIN.
module psum_rd (
  input         clk,
  input         rst_n,
  input         start,
  input  [15:0] base,
  input  [9:0]  f,
  input  [3:0]  ncol,
  input  [4:0]  p,
  input  [15:0] m_str,     // E*F
  input  [3:0]  head,      // ROWS_ACT-1
  output        req,
  output [15:0] addr,
  input         gnt,
  input         rvalid,
  input  [15:0] rdata,
  output        out_valid,
  output [3:0]  out_row,
  output [5:0]  out_col,
  output [15:0] out_data,
  input         out_ready,
  output        busy
);
  reg        act;
  reg [9:0]  x;  reg [3:0] j;  reg [4:0] m;
  reg [15:0] a_x, a_j, a;
  reg [2:0]  occ;
  reg [3:0]  tag_q;
  wire       fv;  wire [19:0] fd;
  wire       pop = fv & out_ready;
  assign req  = act & (occ < 3'd4);
  assign addr = a;
  wire issue = req & gnt;
  assign busy = act | (occ != 3'd0);
  always @(posedge clk) begin
    if (!rst_n) begin
      act <= 1'b0; occ <= 3'd0;
    end else begin
      occ <= occ + {2'd0, issue} - {2'd0, pop};
      if (start) begin
        act <= 1'b1; x <= 0; j <= 0; m <= 0; a_x <= base; a_j <= base; a <= base;
      end else if (issue) begin
        if (m != p - 5'd1) begin
          m <= m + 5'd1; a <= a + m_str;
        end else begin
          m <= 0;
          if (j != ncol - 4'd1) begin
            j <= j + 4'd1; a_j <= a_j + {6'd0, f}; a <= a_j + {6'd0, f};
          end else begin
            j <= 0;
            if (x != f - 10'd1) begin
              x <= x + 10'd1; a_x <= a_x + 16'd1; a_j <= a_x + 16'd1; a <= a_x + 16'd1;
            end else act <= 1'b0;
          end
        end
      end
    end
  end
  always @(posedge clk) if (issue) tag_q <= j;
  eyr_fifo #(.W(20), .AW(2)) u_f (.clk(clk), .rst_n(rst_n), .clr(1'b0),
    .in_valid(rvalid), .in_data({tag_q, rdata}), .in_ready(),
    .out_valid(fv), .out_data(fd), .out_ready(out_ready));
  assign out_valid = fv;
  assign out_row   = head;
  assign out_col   = {2'd0, fd[19:16]};
  assign out_data  = fd[15:0];
endmodule
