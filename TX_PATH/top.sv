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

  bind tx_path tx_rdi_controller_sva #(
      .MB_LANES(pNUM_LANES)
  ) my_tx_rdi_controller_sva (
      .i_clk_l            (i_clk_l),
      .i_reset            (i_reset),
      .i_lane_map_code    (i_lane_map_code),
      .i_lp_irdy          (i_lp_irdy),
      .i_lp_valid         (i_lp_valid),
      .o_pl_trdy          (o_pl_trdy),
      .i_tx_encoding      (i_tx_encoding),
      .o_tx_lfsr_enable   (enable_lfsr),
      .o_tx_lfsr_train    (train),
      .o_data_pattern_type(sel_mux),
      .o_pattern_type     (pattern_type),
      .o_b2l_enable       (B2L_enable),
      .fifo_wr_en         (w_en)
  );

  bind ucie_byte_to_lane tx_rdi_b2l_sva my_tx_rdi_b2l_sva (
      .i_clk_l        (i_clk),
      .i_reset        (i_reset),
      .i_lane_map_code(i_lane_map_code),
      .decoding       (decoding),
      .x8_mode        (x8_mode),
      .x4_mode        (x4_mode),
      .reg_x16_out    (reg_x16_out),
      .reg_x8_out     (reg_x8_out),
      .reg_x4_out     (reg_x4_out),
      .lane_out       (lane_out)
  );

  bind ucie_shift_register_b2l tx_b2l_sr_sva #(
      .INPUT_WIDTH(INPUT_WIDTH)
  ) my_tx_b2l_sr_sva (
      .clk          (clk),
      .rst          (rst),
      .data_in      (data_in),
      .data_in_valid(data_in_valid),
      .data_out     (data_out),
      .b2l_ready    (b2l_ready)
  );

  bind serializer tx_ser_sva my_tx_ser_sva (
      .i_clk         (i_clk),
      .i_reset       (i_reset),
      .i_fifo_empty  (i_fifo_empty),
      .o_fifo_rd_en  (o_fifo_rd_en),
      .o_cur_msg_done(o_cur_msg_done),
      .o_active      (o_active),
      .state         (state),
      .bit_counter   (bit_counter)
  );

  bind tx_path tx_dclk_path_sva #(
      .pNUM_LANES(pNUM_LANES)
  ) my_tx_dclk_path_sva (
      .i_dclk         (i_dclk),
      .reset          (reset),
      .i_tx_encoding  (i_tx_encoding),
      .i_lane_map_code(i_lane_map_code),
      .empty          (empty),
      .msg_done       (msg_done),
      .active         (active),
      .empty_result   (empty_result)
  );
  initial begin
    uvm_resource_db#(virtual ltsm_if)::set("*", "ltsm_vif", ltsm_if);
    uvm_resource_db#(virtual rdi_if)::set("*", "rdi_vif", rdi_if);
    uvm_resource_db#(virtual link_if)::set("*", "link_vif", link_if);
    run_test();
  end
endmodule
