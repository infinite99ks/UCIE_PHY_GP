`include "uvm_macros.svh"
module ing_sva (
    // Clock & reset
    input logic         i_clk,
    input logic         i_reset,

    // u_fifo_traffic (ING_01, ING_05)
    input logic         i_fifo_empty,
    input logic         i_stall_traffic,
    input logic         o_traffic_ready,
    input logic         o_fifo_rd_en,
    input logic [127:0] o_sb_msg,
    input logic [1:0]   state,

    // u_sb_traffic (ING_18)
    input logic         i_traffic_msg_ready,
    input logic [2:0]   srcid,
    input logic [2:0]   dstid,
    input logic         o_traffic_tx_fifo_wr_en,
    input logic         o_traffic_rx_fifo_wr_en,

    // u_tx_msg_enc_dec (ING_14..ING_18)
    input logic         tx_i_empty,
    input logic         tx_i_done,
    input logic         tx_stall_flag,
    input logic         tx_invalid_dec,
    input logic [127:0] tx_i_msg_in,
    input logic         tx_o_req,
    input logic         tx_o_resp,
    input logic         tx_o_valid,
    input logic [8:0]   tx_o_decoding,
    input logic [15:0]  tx_o_info_out,
    input logic [63:0]  tx_o_data_out,

    // u_rx_msg_enc_dec (ING_14..ING_18)
    input logic         rx_i_empty,
    input logic         rx_i_done,
    input logic         rx_stall_flag,
    input logic         rx_invalid_dec,
    input logic [127:0] rx_i_msg_in,
    input logic         rx_o_req,
    input logic         rx_o_resp,
    input logic         rx_o_valid,
    input logic [8:0]   rx_o_decoding,
    input logic [15:0]  rx_o_info_out,
    input logic [63:0]  rx_o_data_out
);
    import uvm_pkg::*;

    property one_cycle_rd;
        @(posedge i_clk) disable iff(i_reset)
        $rose(o_traffic_ready) |=> $fell(o_traffic_ready);
    endproperty
    assert_one_cycle_rd: assert property (one_cycle_rd)
    else `uvm_error("ING_SVA", "assert_one_cycle_rd failed.")

    property stall_output;
        @(posedge i_clk) disable iff(i_reset)
        i_stall_traffic |=> !o_fifo_rd_en && !o_traffic_ready;
    endproperty
    assert_stall_output: assert property(stall_output)
    else `uvm_error("ING_SVA", "assert_stall_output failed.")

    property idle_check;
        @(posedge i_clk) disable iff(i_reset)
        (state == 2'b00 && !i_fifo_empty && !i_stall_traffic) |=> o_fifo_rd_en;
    endproperty
    assert_idle_check: assert property(idle_check)
    else `uvm_error("ING_SVA", "assert_idle_check failed.")

    property stable_msg;
        @(posedge i_clk) disable iff(i_reset)
        $rose(o_traffic_ready) |=> $stable(o_sb_msg);
    endproperty
    assert_stable_msg: assert property(stable_msg)
    else `uvm_error("ING_SVA", "assert_stable_msg failed.")

    property read_on_ready;
        @(posedge i_clk) disable iff(i_reset)
        o_traffic_ready |-> o_fifo_rd_en;
    endproperty
    assert_read_on_ready: assert property(read_on_ready)
    else `uvm_error("ING_SVA", "assert_read_on_ready failed.")

    property dr_on_empty;
        @(posedge i_clk) disable iff(i_reset)
        o_fifo_rd_en |-> $past(!i_fifo_empty, 1);
    endproperty
    assert_dr_on_empty: assert property(dr_on_empty)
    else `uvm_error("ING_SVA", "assert_dr_on_empty failed.")

    property legal_id;
        @(posedge i_clk) disable iff(i_reset)
        o_traffic_tx_fifo_wr_en || o_traffic_rx_fifo_wr_en |-> $past(srcid == 3'b010) && $past(dstid == 3'b110) && $past(i_traffic_msg_ready);
    endproperty
    assert_legal_id: assert property(legal_id)
    else `uvm_error("ING_SVA", "assert_legal_id failed.")

    property one_at_once;
        @(posedge i_clk) disable iff(i_reset)
        !(o_traffic_rx_fifo_wr_en && o_traffic_tx_fifo_wr_en);
    endproperty
    assert_one_at_once: assert property(one_at_once)
    else `uvm_error("ING_SVA", "assert_one_at_once failed.")

    wire tx_cp_ok = (^{tx_i_msg_in[127:96],tx_i_msg_in[93:64]}) == tx_i_msg_in[94];
    wire rx_cp_ok = (^{rx_i_msg_in[127:96],rx_i_msg_in[93:64]}) == rx_i_msg_in[94];
    wire tx_dp_ok = (^{tx_i_msg_in[63: 0]}) == tx_i_msg_in[95];
    wire rx_dp_ok = (^{rx_i_msg_in[63: 0]}) == rx_i_msg_in[95];

    property parity_sets_valid_tx;
        @(posedge i_clk) disable iff(i_reset)
        (!tx_i_empty && !tx_stall_flag && !tx_i_done && !tx_invalid_dec) |=> (tx_o_valid == ($past(tx_cp_ok) && $past(tx_dp_ok)));
    endproperty
    assert_parity_sets_valid_tx: assert property(parity_sets_valid_tx)
    else `uvm_error("ING_SVA", "assert_parity_sets_valid_tx failed.")

    property parity_sets_valid_rx;
        @(posedge i_clk) disable iff(i_reset)
        (!rx_i_empty && !rx_stall_flag && !rx_i_done && !rx_invalid_dec) |=> (rx_o_valid == ($past(rx_cp_ok) && $past(rx_dp_ok)));
    endproperty
    assert_parity_sets_valid_rx: assert property(parity_sets_valid_rx)
    else `uvm_error("ING_SVA", "assert_parity_sets_valid_rx failed.")
    
    property tx_hold_until_done;
        @(posedge i_clk) disable iff(i_reset)
        (tx_o_req || tx_o_resp) && !tx_i_done |=> $stable(tx_o_req) && $stable(tx_o_resp) && $stable(tx_o_valid) && $stable(tx_o_info_out) && $stable(tx_o_data_out) && $stable(tx_o_decoding);
    endproperty
    assert_tx_hold_until_done: assert property(tx_hold_until_done)
    else `uvm_error("ING_SVA", "assert_tx_hold_until_done failed.")

    property rx_hold_until_done;
        @(posedge i_clk) disable iff(i_reset)
        (rx_o_req || rx_o_resp) && !rx_i_done |=> $stable(rx_o_req) && $stable(rx_o_resp) && $stable(rx_o_valid) && $stable(rx_o_info_out) && $stable(rx_o_data_out) && $stable(rx_o_decoding);
    endproperty
    assert_rx_hold_until_done: assert property(rx_hold_until_done)
    else `uvm_error("ING_SVA", "assert_rx_hold_until_done failed.")

    property tx_silent_drop;
        @(posedge i_clk) disable iff(i_reset)
        tx_invalid_dec && !tx_stall_flag && !tx_i_done |=> (!tx_o_req && !tx_o_resp && !tx_o_valid);
    endproperty
    assert_tx_silent_drop: assert property(tx_silent_drop)
    else `uvm_error("ING_SVA", "assert_tx_silent_drop failed.")

    property rx_silent_drop;
        @(posedge i_clk) disable iff(i_reset)
        rx_invalid_dec && !rx_stall_flag && !rx_i_done |=> (!rx_o_req && !rx_o_resp && !rx_o_valid);
    endproperty
    assert_rx_silent_drop: assert property(rx_silent_drop)
    else `uvm_error("ING_SVA", "assert_rx_silent_drop failed.")
    
endmodule