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
  logic signed [DATA_WIDTH-1:0]   mac;

  assign product  = $signed(x_reg) * $signed(w_in);
  assign mac   = $signed(y_in) + $signed(product[DATA_WIDTH-1:0]);
  assign x_out = x_reg;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      x_reg <= 1'b0;
      y_out <= 1'b0;
    end else begin
      x_reg <= x_in;
      y_out <= mac;
    end
  end

endmodule