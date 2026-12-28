//----------------------------------------------------------------------
// Internal i_dclk Assertions
// Covers:
//   - serializer: TX-INT-21 to TX-INT-23
//----------------------------------------------------------------------
`include "uvm_macros.svh"

module tx_ser_sva (
    input logic       i_clk,
    input logic       i_reset,
    input logic       i_fifo_empty,
    input logic       o_fifo_rd_en,
    input logic       o_cur_msg_done,
    input logic       o_active,
    input logic       state,
    input logic [6:0] bit_counter
);

  import uvm_pkg::*;

  localparam logic ST_IDLE = 1'b0;
  localparam logic ST_TX   = 1'b1;

  property count_up;
    @(posedge i_clk) disable iff (i_reset) (
        state == ST_TX && bit_counter < 64
    ) |=> (bit_counter == ($past(
        bit_counter
    ) + 1));
  endproperty

  property wrap_no_idle;
    @(posedge i_clk) disable iff (i_reset) (state==ST_TX &&!i_fifo_empty&&bit_counter==64)|=>(state==ST_TX&&bit_counter==1);
  endproperty

  property done_signal;
    @(posedge i_clk) disable iff (i_reset) o_cur_msg_done === (bit_counter == 64 && state == ST_TX);
  endproperty


  property o_active_high;
    @(posedge i_clk) disable iff (i_reset) o_active === (state === ST_TX);
  endproperty
  property idle_serializer;
    @(posedge i_clk) disable iff (i_reset) (i_fifo_empty&&bit_counter==64)|=>(state==ST_IDLE &&i_fifo_empty)[*0:$] ##1
   (i_fifo_empty==0 &&state==ST_IDLE )##1 
   state==ST_TX;
  endproperty

  property reload_fifo;
    @(posedge i_clk) disable iff (i_reset)
  (state == ST_TX && bit_counter == 64 && i_fifo_empty) |-> (o_fifo_rd_en === 1'b0);
  endproperty

  // TX-INT-21: Serializer word boundary & done pulse
  covr_count_up :
  cover property (count_up);
  asrt_count_up :
  assert property (count_up)
  else
    `uvm_error("SVA_INT_SER",
               $sformatf("TX-INT-21: bit_counter did not increment by 1 (now=%0d)", $sampled(bit_counter)))

  covr_wrap_no_idle :
  cover property (wrap_no_idle);
  asrt_wrap_no_idle :
  assert property (wrap_no_idle)
  else
    `uvm_error("SVA_INT_SER",
               $sformatf("TX-INT-21: Did not wrap to ST_TX/bit_counter=1 with non-empty FIFO (state=%0b cnt=%0d)",
                         $sampled(state), $sampled(bit_counter)))

  covr_done_signal :
  cover property (done_signal);
  asrt_done_signal :
  assert property (done_signal)
  else
    `uvm_error("SVA_INT_SER",
               $sformatf("TX-INT-21: o_cur_msg_done=%0b mismatch at state=%0b bit_counter=%0d",
                         $sampled(o_cur_msg_done), $sampled(state), $sampled(bit_counter)))

  // TX-INT-22: Serializer idle and restart
  covr_o_active_high :
  cover property (o_active_high);
  asrt_o_active_high :
  assert property (o_active_high)
  else
    `uvm_error("SVA_INT_SER",
               $sformatf("TX-INT-22: o_active=%0b did not match state=%0b", $sampled(o_active), $sampled(state)))

  covr_idle_serializer :
  cover property (idle_serializer);
  asrt_idle_serializer :
  assert property (idle_serializer)
  else
    `uvm_error("SVA_INT_SER",
               "TX-INT-22: Serializer failed idle/restart transition on FIFO empty/non-empty")

  // TX-INT-23: No FIFO read at word boundary when FIFO is empty
  covr_reload_fifo :
  cover property (reload_fifo);
  asrt_reload_fifo :
  assert property (reload_fifo)
  else
    `uvm_error("SVA_INT_SER",
               "TX-INT-23: o_fifo_rd_en asserted at bit_counter=64 while i_fifo_empty=1 (stale reload bug)")

endmodule
