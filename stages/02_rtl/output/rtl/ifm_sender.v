// Ifmap sender (spec 4.7 step 3): reads ifmap values from GLB port A in the order
// for w < WU: for k < NK: for y' < NY: for cq < Q, and sends them on the ifmap GIN
// with tag (row = k, col = y'). Credit-based: at most 4 reads outstanding.
module ifm_sender (
  input         clk,
  input         rst_n,
  input         start,
  input  [15:0] base,
  input  [9:0]  wu,
  input  [3:0]  nk,
  input  [5:0]  ny,
  input  [3:0]  q,
  input  [15:0] w_str,
  input  [15:0] hw,
  input  [15:0] k_str,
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
  reg [9:0]  w;  reg [3:0] k;  reg [5:0] yy;  reg [3:0] cq;
  reg [15:0] a_w, a_k, a_y, a;
  reg [2:0]  occ;
  reg [9:0]  tag_q;
  wire       fv;  wire [25:0] fd;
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
        act <= 1'b1; w <= 0; k <= 0; yy <= 0; cq <= 0;
        a_w <= base; a_k <= base; a_y <= base; a <= base;
      end else if (issue) begin
        if (cq != q - 4'd1) begin
          cq <= cq + 4'd1; a <= a + hw;
        end else begin
          cq <= 0;
          if (yy != ny - 6'd1) begin
            yy <= yy + 6'd1; a_y <= a_y + w_str; a <= a_y + w_str;
          end else begin
            yy <= 0;
            if (k != nk - 4'd1) begin
              k <= k + 4'd1; a_k <= a_k + k_str; a_y <= a_k + k_str; a <= a_k + k_str;
            end else begin
              k <= 0;
              if (w != wu - 10'd1) begin
                w <= w + 10'd1; a_w <= a_w + 16'd1;
                a_k <= a_w + 16'd1; a_y <= a_w + 16'd1; a <= a_w + 16'd1;
              end else begin
                act <= 1'b0;
              end
            end
          end
        end
      end
    end
  end
  always @(posedge clk) if (issue) tag_q <= {k, yy};
  eyr_fifo #(.W(26), .AW(2)) u_f (.clk(clk), .rst_n(rst_n), .clr(1'b0),
    .in_valid(rvalid), .in_data({tag_q, rdata}), .in_ready(),
    .out_valid(fv), .out_data(fd), .out_ready(out_ready));
  assign out_valid = fv;
  assign out_row   = fd[25:22];
  assign out_col   = fd[21:16];
  assign out_data  = fd[15:0];
endmodule
