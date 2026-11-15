module systolic_array_top #(
  parameter DATA_WIDTH = 8
) (
  input  logic clk,
  input  logic rst_n,
  input  logic signed [DATA_WIDTH-1:0] x_in,
  input  logic signed [DATA_WIDTH-1:0] y_prev,
  input  logic signed [DATA_WIDTH-1:0] w1,
  input  logic signed [DATA_WIDTH-1:0] w2,
  input  logic signed [DATA_WIDTH-1:0] w3,
  output logic signed [DATA_WIDTH-1:0] y_result
);

  logic signed [DATA_WIDTH-1:0] x2;
  logic signed [DATA_WIDTH-1:0] x1;
  logic signed [DATA_WIDTH-1:0] x_ignored;
  logic signed [DATA_WIDTH-1:0] y1;
  logic signed [DATA_WIDTH-1:0] y2;

  systolic_slice #(.DATA_WIDTH(DATA_WIDTH)) slice3 (.clk   (clk),.rst_n (rst_n),.x_in  (x_in),.w_in  (w3),
    .y_in  (y2),.x_out (x2),.y_out (y_result));
  systolic_slice #(.DATA_WIDTH(DATA_WIDTH)) slice2 (.clk   (clk),.rst_n (rst_n),.x_in  (x2),.w_in  (w2),
    .y_in  (y1),.x_out (x1),.y_out (y2));
  systolic_slice #(.DATA_WIDTH(DATA_WIDTH)) slice1 (.clk   (clk),.rst_n (rst_n),.x_in  (x1),.w_in  (w1),
    .y_in  (y_prev),.x_out (x_ignored),.y_out (y1));

endmodule