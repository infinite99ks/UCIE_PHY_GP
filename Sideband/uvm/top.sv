`include "CYCLE.sv"
`include "uvm_macros.svh"
module top #(parameter int unsigned I_CLK_PHASE_PS = 625);
  import uvm_pkg::*; // import uvm base  classes
  import  tb_pkg::*; // import testbench classes

  logic       i_clk;
  logic       i_800MHz_clk;

  // Instantiate clkgen
  clkgen         #(.I_CLK_PHASE_PS (I_CLK_PHASE_PS))
                ck(
                  .i_clk        (i_clk),
                  .i_800MHz_clk  (i_800MHz_clk)
                );

    ltsm_bfm ltsm (
        .i_clk         (i_clk),
        .i_800MHz_clk   (i_800MHz_clk)
    );

    tx_bfm tx (
        .i_clk         (i_clk),
        .i_800MHz_clk   (i_800MHz_clk),
        .i_reset       (ltsm.i_reset)
    );

    rx_bfm rx (
        .i_clk         (i_clk),
        .i_800MHz_clk   (i_800MHz_clk),
        .i_reset       (ltsm.i_reset)
    );

    phylink_bfm phy (
        .i_clk         (i_clk),
        .i_800MHz_clk   (i_800MHz_clk),
        .i_sb_init_start(ltsm.i_sb_init_start),
        .i_reset       (ltsm.i_reset)
    );

  ucie_sb_top dut (
        // Clocks, reset, and SBINIT control
        .i_clk             (i_clk),
        .i_reset           (ltsm.i_reset),
        .i_800MHz_clk       (i_800MHz_clk),
        .i_sb_init_start   (ltsm.i_sb_init_start),
        .i_timer_1ms       (ltsm.i_timer_1ms),
        .o_sb_ready        (ltsm.o_sb_ready),

        // TX FSM interface
        .i_tx_sb_req       (tx.i_tx_sb_req),
        .i_tx_sb_rsp       (tx.i_tx_sb_rsp),
        .i_tx_sb_done      (tx.i_tx_sb_done),
        .i_tx_data         (tx.i_tx_data),
        .i_tx_encoding     (tx.i_tx_encoding),
        .i_tx_info         (tx.i_tx_info),
        .o_sb_tx_req       (tx.o_sb_tx_req),
        .o_sb_tx_rsp       (tx.o_sb_tx_rsp),
        .o_sb_tx_done      (tx.o_sb_tx_done),
        .o_tx_data         (tx.o_tx_data),
        .o_tx_decoding     (tx.o_tx_decoding),
        .o_tx_info         (tx.o_tx_info),
        .o_tx_valid        (tx.o_tx_valid),

        // RX FSM interface
        .i_rx_sb_req       (rx.i_rx_sb_req),
        .i_rx_sb_rsp       (rx.i_rx_sb_rsp),
        .i_rx_sb_done      (rx.i_rx_sb_done),
        .i_rx_data         (rx.i_rx_data),
        .i_rx_encoding     (rx.i_rx_encoding),
        .i_rx_info         (rx.i_rx_info),
        .o_sb_rx_req       (rx.o_sb_rx_req),
        .o_sb_rx_rsp       (rx.o_sb_rx_rsp),
        .o_sb_rx_done      (rx.o_sb_rx_done),
        .o_rx_data         (rx.o_rx_data),
        .o_rx_decoding     (rx.o_rx_decoding),
        .o_rx_info         (rx.o_rx_info),
        .o_rx_valid        (rx.o_rx_valid),

        // Serial link
        .i_rx_sb_clk       (phy.i_rx_sb_clk),
        .i_rx_sb_data      (phy.i_rx_sb_data),
        .o_tx_sb_clk       (phy.o_tx_sb_clk),
        .o_tx_sb_data      (phy.o_tx_sb_data),
        .o_sb_cur_msg_done (phy.o_sb_cur_msg_done)
    );

    // SBINIT SVA checker
    sbinit_sva sva (
        .i_clk           (i_clk),
        .i_800MHz_clk    (i_800MHz_clk),
        .i_reset         (ltsm.i_reset),
        .i_sb_init_start (ltsm.i_sb_init_start),
        .i_timer_1ms     (ltsm.i_timer_1ms),
        .o_sb_ready      (ltsm.o_sb_ready),
        .i_rx_sb_clk     (phy.i_rx_sb_clk),
        .i_rx_sb_data    (phy.i_rx_sb_data),
        .o_tx_sb_clk     (phy.o_tx_sb_clk),
        .o_tx_sb_data    (phy.o_tx_sb_data),
        .o_sb_cur_msg_done (phy.o_sb_cur_msg_done)
    );

    // Ingress white-box SVA checker
    ing_sva u_ing_sva (
        .i_clk                   (i_clk),
        .i_reset                 (ltsm.i_reset),

        // u_fifo_traffic (ING_01, ING_05)
        .i_fifo_empty            (dut.u_sideband_in.u_fifo_traffic.i_fifo_empty),
        .i_stall_traffic         (dut.u_sideband_in.u_fifo_traffic.i_stall_traffic),
        .o_traffic_ready         (dut.u_sideband_in.u_fifo_traffic.o_traffic_ready),
        .o_fifo_rd_en            (dut.u_sideband_in.u_fifo_traffic.o_fifo_rd_en),
        .o_sb_msg                (dut.u_sideband_in.u_fifo_traffic.o_sb_msg),
        .state                   (dut.u_sideband_in.u_fifo_traffic.state),

        // u_sb_traffic (ING_18)
        .i_traffic_msg_ready     (dut.u_sb_traffic.i_traffic_msg_ready),
        .srcid                   (dut.u_sb_traffic.srcid),
        .dstid                   (dut.u_sb_traffic.dstid),
        .o_traffic_tx_fifo_wr_en (dut.u_sb_traffic.o_traffic_tx_fifo_wr_en),
        .o_traffic_rx_fifo_wr_en (dut.u_sb_traffic.o_traffic_rx_fifo_wr_en),

        // u_tx_msg_enc_dec (ING_14..ING_18)
        .tx_i_empty              (dut.u_tx_msg.u_tx_msg_enc_dec.i_empty),
        .tx_i_done               (dut.u_tx_msg.u_tx_msg_enc_dec.i_done),
        .tx_stall_flag           (dut.u_tx_msg.u_tx_msg_enc_dec.stall_flag),
        .tx_invalid_dec          (dut.u_tx_msg.u_tx_msg_enc_dec.invalid_dec),
        .tx_i_msg_in             (dut.u_tx_msg.u_tx_msg_enc_dec.i_msg_in),
        .tx_o_req                (dut.u_tx_msg.u_tx_msg_enc_dec.o_req),
        .tx_o_resp               (dut.u_tx_msg.u_tx_msg_enc_dec.o_resp),
        .tx_o_valid              (dut.u_tx_msg.u_tx_msg_enc_dec.o_valid),
        .tx_o_decoding           (dut.u_tx_msg.u_tx_msg_enc_dec.o_decoding),
        .tx_o_info_out           (dut.u_tx_msg.u_tx_msg_enc_dec.o_info_out),
        .tx_o_data_out           (dut.u_tx_msg.u_tx_msg_enc_dec.o_data_out),

        // u_rx_msg_enc_dec (ING_14..ING_18)
        .rx_i_empty              (dut.u_rx_msg.u_rx_msg_enc_dec.i_empty),
        .rx_i_done               (dut.u_rx_msg.u_rx_msg_enc_dec.i_done),
        .rx_stall_flag           (dut.u_rx_msg.u_rx_msg_enc_dec.stall_flag),
        .rx_invalid_dec          (dut.u_rx_msg.u_rx_msg_enc_dec.invalid_dec),
        .rx_i_msg_in             (dut.u_rx_msg.u_rx_msg_enc_dec.i_msg_in),
        .rx_o_req                (dut.u_rx_msg.u_rx_msg_enc_dec.o_req),
        .rx_o_resp               (dut.u_rx_msg.u_rx_msg_enc_dec.o_resp),
        .rx_o_valid              (dut.u_rx_msg.u_rx_msg_enc_dec.o_valid),
        .rx_o_decoding           (dut.u_rx_msg.u_rx_msg_enc_dec.o_decoding),
        .rx_o_info_out           (dut.u_rx_msg.u_rx_msg_enc_dec.o_info_out),
        .rx_o_data_out           (dut.u_rx_msg.u_rx_msg_enc_dec.o_data_out)
    );

    // ING_12 / ING_13 CDC SVAs
    bind top.dut.u_sideband_in.u_deser deser_cdc_sva #(
        .pDESER_WIDTH (pDESER_WIDTH)
    ) u_deser_sva (.*);

    bind top.dut.u_sideband_in.u_rx_deser_fifo fifo_gray_sva #(
        .AW ($clog2(pFIFO_DEPTH))
    ) u_fifo_sva (.*);
    
  initial begin
    uvm_resource_db#(virtual ltsm_bfm)::set("*", "vif", ltsm);
    uvm_resource_db#(virtual tx_bfm)::set("*", "vif", tx);
    uvm_resource_db#(virtual rx_bfm)::set("*", "vif", rx);
    uvm_resource_db#(virtual phylink_bfm)::set("*", "vif", phy);
    uvm_config_db#(int unsigned)::set(null, "*", "I_CLK_PHASE_PS", I_CLK_PHASE_PS);
    run_test();
  end
endmodule
