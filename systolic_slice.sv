module systolic_slice #(
  parameter DATA_WIDTH = 8
) (
  input  logic clk,
  input  logic rst_n,
  input  logic signed [DATA_WIDTH-1:0] x_in,
  input  logic signed [DATA_WIDTH-1:0] w_in,
  input  logic signed [DATA_WIDTH-1:0] y_in,
  output logic signed [DATA_WIDTH-1:0] x_out,
  output logic signed [DATA_WIDTH-1:0] y_out
);

  logic signed [DATA_WIDTH-1:0]   x_reg;
  logic signed [2*DATA_WIDTH-1:0] product;
  logic signed [DATA_WIDTH-1:0]   prod_lat;

  assign product = x_reg * w_in;
  assign x_out   = x_reg;

  always_latch begin
    if (!rst_n)
      prod_lat = 0;
    else if (!clk)
      prod_lat = product[DATA_WIDTH-1:0];
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      x_reg <= 0;
      y_out <= 0;
    end else begin
      x_reg <= x_in;
      y_out <= y_in + prod_lat;
    end
  end

endmodule