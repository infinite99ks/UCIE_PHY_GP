`include "CYCLE.sv"
module clkgen#(
    parameter int unsigned I_CLK_PHASE_PS = 0)
  (
  output logic i_clk,
  output logic i_800MHz_clk);

  initial begin
    i_clk <= '0;

    @(posedge i_800MHz_clk);
        if (I_CLK_PHASE_PS != 0)
            #(I_CLK_PHASE_PS * 1ps);
    
    i_clk <='1;
    forever #(`CYCLE_I_CLK/2) i_clk = ~i_clk;
  end

  initial begin
    i_800MHz_clk <= '0;
    forever #(`CYCLE_800M/2) i_800MHz_clk = ~i_800MHz_clk;
  end
endmodule 
