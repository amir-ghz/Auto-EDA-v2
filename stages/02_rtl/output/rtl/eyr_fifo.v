// Synchronous FIFO, power-of-two depth, registered full/empty flags.
// in_ready and out_valid come straight from flops (good for macro boundaries).
module eyr_fifo #(
  parameter W  = 16,
  parameter AW = 2               // depth = 2**AW
) (
  input              clk,
  input              rst_n,      // synchronous, active low
  input              clr,        // synchronous flush (drops stored entries)
  input              in_valid,
  input  [W-1:0]     in_data,
  output             in_ready,
  output             out_valid,
  output [W-1:0]     out_data,
  input              out_ready
);
  localparam D = 1 << AW;
  reg [W-1:0]  mem [0:D-1];
  reg [AW-1:0] wp, rp;
  reg [AW:0]   cnt;
  reg          full_r, nempty_r;
  wire push = in_valid & ~full_r;
  wire pop  = out_ready & nempty_r;
  wire [AW:0] cnt_n = cnt + {{AW{1'b0}}, push} - {{AW{1'b0}}, pop};
  assign in_ready  = ~full_r;
  assign out_valid = nempty_r;
  assign out_data  = mem[rp];
  always @(posedge clk) begin
    if (!rst_n || clr) begin
      wp <= 0; rp <= 0; cnt <= 0; full_r <= 1'b0; nempty_r <= 1'b0;
    end else begin
      if (push) wp <= wp + 1'b1;
      if (pop)  rp <= rp + 1'b1;
      cnt      <= cnt_n;
      full_r   <= (cnt_n == D);
      nempty_r <= (cnt_n != 0);
    end
  end
  always @(posedge clk) if (push) mem[wp] <= in_data;
endmodule
