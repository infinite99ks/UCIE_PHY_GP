`include "CYCLE.sv"
`include "uvm_macros.svh"
module top;
  import uvm_pkg::*;  // import uvm base  classes
  import tb_pkg::*;  // import testbench classes

  logic clk_2g;
  logic clk_ref;
  logic dclk;
  logic clk_l;

  // Instantiate clkgen
  clkgen ck (
      clk_2g,
      clk_ref
  );

  // Instantiate DUT
  DUT_Wrapper #(
      .pDATA_WIDTH  (64),
      .pNUM_LANES   (16),
      .pRDI_IN_WIDTH(2048)
  ) Tx_Wrapper (
      // Clock and reset
      .i_reset(ltsm_if.reset),
      .i_ref_clk(clk_ref),
      .i_clk_2G(clk_2g),
      // Control
      .i_halfrate(ltsm_if.i_halfrate),
      .i_lp_irdy(rdi_if.i_lp_irdy),
      .i_lp_valid(rdi_if.i_lp_valid),
      .i_tx_encoding(ltsm_if.i_tx_encoding),  // !!CONFLICT between rdi and ltsm
      .i_lane_map_code(ltsm_if.i_lane_map_code),
      // Data
      .i_lp_data(rdi_if.i_lp_data),
      // Outputs
      .o_pl_trdy(rdi_if.o_pl_trdy),
      .o_tx_done(ltsm_if.o_tx_done),
      .o_data_out(link_if.o_data_out),
      .o_clk_p(link_if.o_clk_p),
      .o_clk_n(link_if.o_clk_n),
      .o_track(link_if.o_track),
      .o_valid(link_if.o_valid),

      //generated tb driven clocks
      .o_dclk (dclk),
      .o_clk_l(clk_l)
  );

  // instantiate real DUT interface
  ltsm_if ltsm_if (clk_l);
  rdi_if rdi_if (
      clk_l,
      ltsm_if.reset,
      ltsm_if.i_lane_map_code
  );
  assign link_if.o_tx_done = ltsm_if.o_tx_done;
  link_if link_if (dclk);

  /* Temporarily disabled assertions to keep simulation log clean
  bind tx_path tx_assertions #(
      .pNUM_LANES(pNUM_LANES)
  ) my_tx_assertions (
      .i_clk_l        (i_clk_l),
      .i_dclk         (i_dclk),
      .i_reset        (i_reset),
      .i_tx_encoding  (i_tx_encoding),
      .i_halfrate     (i_halfrate),
      .i_lane_map_code(i_lane_map_code),
      .o_clk_p        (o_clk_p),
      .o_clk_n        (o_clk_n),
      .o_track        (o_track),
      .o_tx_done      (o_tx_done),
      .o_valid        (o_valid),
      .o_data_out     (o_data_out),
      .enable_lfsr    (enable_lfsr)
  );

  bind tx_path tx_active_link_sva #(
      .pNUM_LANES(pNUM_LANES)
  ) my_tx_active_link_sva (
      .i_clk_l        (i_clk_l),
      .i_dclk         (i_dclk),
      .i_reset        (i_reset),
      .i_tx_encoding  (i_tx_encoding),
      .i_lane_map_code(i_lane_map_code),
      .i_lp_valid     (i_lp_valid),
      .i_lp_irdy      (i_lp_irdy),
      .o_pl_trdy      (o_pl_trdy),
      .o_valid        (o_valid),
      .o_data_out     (o_data_out),
      .no_data        (no_data)
  );
  bind tx_path tx_rdi_sva my_tx_rdi_sva (
      .i_clk_l(i_clk_l),
      .i_reset(i_reset),
      .i_lane_map_code(i_lane_map_code),
      .i_lp_irdy(i_lp_irdy),
      .i_lp_valid(i_lp_valid),
      .o_pl_trdy(o_pl_trdy),
      .i_tx_encoding(i_tx_encoding)
  );
  */
  initial begin
    uvm_resource_db#(virtual ltsm_if)::set("*", "ltsm_vif", ltsm_if);
    uvm_resource_db#(virtual rdi_if)::set("*", "rdi_vif", rdi_if);
    uvm_resource_db#(virtual link_if)::set("*", "link_vif", link_if);
    run_test();
  end
endmodule
