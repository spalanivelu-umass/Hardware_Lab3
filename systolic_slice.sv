module systolic_slice #(
  parameter DATA_WIDTH = 8
) (
  input  wire clk,
  input  wire rst_n,
  input  wire signed [DATA_WIDTH-1:0] x_in,
  input  wire signed [DATA_WIDTH-1:0] w_in,
  input  wire signed [DATA_WIDTH-1:0] y_in,
  output wire signed [DATA_WIDTH-1:0] x_out,
  output reg  signed [DATA_WIDTH-1:0] y_out
);

  reg  signed [DATA_WIDTH-1:0]   x_reg;
  wire signed [2*DATA_WIDTH-1:0] prod;
  wire signed [DATA_WIDTH-1:0]   mac;

  assign prod  = $signed(x_reg) * $signed(w_in);
  assign mac   = $signed(y_in) + $signed(prod[DATA_WIDTH-1:0]);
  assign x_out = x_reg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      x_reg <= {DATA_WIDTH{1'b0}};
      y_out <= {DATA_WIDTH{1'b0}};
    end else begin
      x_reg <= x_in;
      y_out <= mac;
    end
  end

endmodule