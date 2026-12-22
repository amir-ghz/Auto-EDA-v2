// Psum writer (spec 4.7 step 5): takes row-0 psums from the GON in the order
// for x < F: for j < COLS_ACT: for m < P and writes them to GLB port B (highest priority).
module psum_wr (
  input         clk,
  input         rst_n,
  input         start,
  input  [15:0] base,
  input  [9:0]  f,
  input  [3:0]  ncol,
  input  [4:0]  p,
  input  [15:0] m_str,
  output [3:0]  gon_sel,
  input         in_valid,
  input  [15:0] in_data,
  output        in_ready,
  output        req,
  output [15:0] addr,
  output [15:0] wdata,
  output        busy
);
  reg        act;
  reg [9:0]  x;  reg [3:0] j;  reg [4:0] m;
  reg [15:0] a_x, a_j, a;
  assign gon_sel  = j;
  assign in_ready = act;
  assign req      = act & in_valid;
  assign addr     = a;
  assign wdata    = in_data;
  assign busy     = act;
  always @(posedge clk) begin
    if (!rst_n) begin
      act <= 1'b0;
    end else if (start) begin
      act <= 1'b1; x <= 0; j <= 0; m <= 0; a_x <= base; a_j <= base; a <= base;
    end else if (req) begin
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
endmodule
