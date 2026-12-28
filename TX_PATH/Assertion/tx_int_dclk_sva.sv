//----------------------------------------------------------------------
// Internal i_dclk Assertions
// Covers:
//   - serializer: TX-INT-21 to TX-INT-23
//   - tx_path:    TX-INT-24 (lockstep), TX-INT-11 (decoder slices)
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

module tx_dclk_path_sva #(
    parameter int pNUM_LANES = 16
) (
    input logic                  i_dclk,
    input logic                  reset,
    input logic [           8:0] i_tx_encoding,
    input logic [           2:0] i_lane_map_code,
    input logic [pNUM_LANES-1:0] empty,
    input logic [pNUM_LANES-1:0] msg_done,
    input logic [pNUM_LANES-1:0] active,
    input logic                  empty_result
);

  import uvm_pkg::*;
  import ltsm_shared_pkg::*;

  wire in_active = (ltsm_encodings_e'(i_tx_encoding) == ENC_ACTIVE);

  property empty_decoder;
  @(posedge i_dclk) disable iff(reset)
  case(i_lane_map_code)
  3'b001:empty_result===&empty[7:0];
  3'b010:empty_result===&empty[15:8];
  3'b011:empty_result===&empty;
  3'b100:empty_result===&empty[3:0];
  3'b101:empty_result===&empty[7:4];
  default:empty_result===1'b1;
  endcase
  endproperty
  property lanes_lockstep(vec);
    @(posedge i_dclk) disable iff (reset || !in_active)
    case (i_lane_map_code)
      3'b001:  vec[7:0]  === 8'h00    || vec[7:0]  === 8'hFF;
      3'b010:  vec[15:8] === 8'h00    || vec[15:8] === 8'hFF;
      3'b011:  vec       === 16'h0000 || vec       === 16'hFFFF;
      3'b100:  vec[3:0]  === 4'h0     || vec[3:0]  === 4'hF;
      3'b101:  vec[7:4]  === 4'h0     || vec[7:4]  === 4'hF;
      default: 1'b1;
    endcase
  endproperty

  // TX-INT-11: Empty decoder active-slice check (catches 3'b101 [15:12] RTL bug)
  covr_empty_decoder :
  cover property (empty_decoder);
  asrt_empty_decoder :
  assert property (empty_decoder)
  else
    `uvm_error("SVA_INT_DCLK",
               $sformatf("TX-INT-11: emp_dec o_empty=%0b mismatch for map=%03b empty=%04h",
                         empty_result, i_lane_map_code, empty))

  // TX-INT-24: Active lanes rise and fall in lockstep
  covr_active_lockstep :
  cover property (lanes_lockstep(active));
  asrt_active_lockstep :
  assert property (lanes_lockstep(active))
  else
    `uvm_error("SVA_INT_DCLK",
               $sformatf("TX-INT-24: active lanes out of lockstep for map=%03b active=%04h",
                         i_lane_map_code, active))

  covr_msg_done_lockstep :
  cover property (lanes_lockstep(msg_done));
  asrt_msg_done_lockstep :
  assert property (lanes_lockstep(msg_done))
  else
    `uvm_error("SVA_INT_DCLK",
               $sformatf("TX-INT-24: msg_done lanes out of lockstep for map=%03b msg_done=%04h",
                         i_lane_map_code, msg_done))

endmodule
