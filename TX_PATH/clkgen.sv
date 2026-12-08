`include "CYCLE.sv"
module clkgen (
  output logic clk_2g,
  output logic clk_ref);

  initial begin
    clk_2g <= '0;
    forever #(`CYCLE_2G/2) clk_2g = ~clk_2g;
  end

  initial begin
    clk_ref <= '0;
    forever #(`CYCLE_REF/2) clk_ref = ~clk_ref;
  end
endmodule 
