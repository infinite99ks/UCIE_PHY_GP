`include "CYCLE.sv"
module clkgen (
  output logic clk);

  initial begin
    clk <= '0;
    forever #(`CYCLE/2) clk = ~clk;
  end
endmodule 
