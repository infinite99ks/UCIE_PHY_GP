//------------------------------------------------------------
// Janick's textbook method to generates 2 synchronized clocks
// with no delta cycle racing conditions
//------------------------------------------------------------
module clk_div(
    input logic clk_ref,
    output logic clk_l,
    output logic clk_d,
);
    
    logic div_cnt[5:0] = 6'd0;

    always @(clk_ref) begin
    clk_d <= clk_ref; // div-by-1 re-derived base clock
    if (clk_ref == 1'b1) begin
        clk_l   <= ~div_cnt[5];      // High for counts 0..31, Low for 32..63
        div_cnt <= div_cnt + 6'd1;
    end
  end
endmodule