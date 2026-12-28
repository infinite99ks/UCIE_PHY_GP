//----------------------------------------------------------------------
// Internal i_clk_l Assertions
// Covers:
//   - tx_controller:     TX-INT-01 to TX-INT-05
//   - ucie_byte_to_lane: TX-INT-06, TX-INT-07, TX-INT-10
//   - tx_LFSR_top:       Row 149 (LFSR does not advance during gaps)
//----------------------------------------------------------------------
`include "uvm_macros.svh"
module tx_rdi_controller_sva #(
    parameter int unsigned MB_LANES = 16
) (
    input logic i_clk_l,
    input logic i_reset,
    input logic [2:0] i_lane_map_code,
    input logic i_lp_irdy,
    input logic i_lp_valid,
    input logic o_pl_trdy,
    input logic [8:0] i_tx_encoding,


    input logic [MB_LANES-1:0] o_tx_lfsr_enable,
    input logic                o_tx_lfsr_train,
    input logic                o_data_pattern_type,
    input logic [         1:0] o_pattern_type,
    input logic                o_b2l_enable,
    input logic [MB_LANES-1:0] fifo_wr_en
);

  import uvm_pkg::*;
  import ltsm_shared_pkg::*;

  wire in_active = ltsm_encodings_e'(i_tx_encoding) == ENC_ACTIVE;
  wire flit_accepted = in_active && i_lp_irdy && i_lp_valid && o_pl_trdy;
  wire [2:0] lane_mode = {
    i_lane_map_code == DEGRADE_TO_0_15_LANES,
    i_lane_map_code inside {DEGRADE_TO_8_15_LANES, DEGRADE_TO_0_7_LANES},
    i_lane_map_code inside {DEGRADE_TO_0_3_LANES, DEGRADE_TO_4_7_LANES}
  };

  property b2l_enable_active;
    @(posedge i_clk_l) disable iff (i_reset) o_b2l_enable |-> in_active;
  endproperty

  property write_window_len(mode, window);
    @(posedge i_clk_l)disable iff(i_reset ||!in_active)  
       (flit_accepted&&mode)|=>
       (fifo_wr_en===16'hffff&&o_tx_lfsr_enable===16'hffff)[*window]##1
       (o_pl_trdy&&fifo_wr_en===16'h0000&&o_tx_lfsr_enable===16'h0000);
  endproperty

  property lfsr_in_active;
    @(posedge i_clk_l)disable iff(i_reset ||!in_active)
    in_active |-> (o_tx_lfsr_train===0 && o_data_pattern_type===1&&o_pattern_type===2'b11);
  endproperty

  property reset_values;
    @(posedge i_clk_l) disable iff (i_reset) $past(
        i_reset === 1
    ) |-> (o_tx_lfsr_enable === 16'h0000 && fifo_wr_en === 16'h0000);
  endproperty
  ///////////////////////////////////////////////////////////////////////////////////
  // COVER AND ASSERT PROPERTIES (tx_controller: TX-INT-01 to TX-INT-05)
  ///////////////////////////////////////////////////////////////////////////////////

  // TX-INT-01: o_b2l_enable high only in ACTIVE
  covr_b2l_enable_active :
  cover property (b2l_enable_active);
  asrt_b2l_enable_active :
  assert property (b2l_enable_active)
  else `uvm_error("SVA_INT_CTRL", "TX-INT-01: o_b2l_enable was high outside ENC_ACTIVE")

  // TX-INT-02 & TX-INT-03: Write / LFSR enable window matches words released (x16=2, x8=4, x4=8)
  covr_write_window_x16 :
  cover property (write_window_len(lane_mode[2], 2));
  asrt_write_window_x16 :
  assert property (write_window_len(lane_mode[2], 2))
  else
    `uvm_error("SVA_INT_CTRL",
               "TX-INT-02/03: x16 fifo_wr_en / o_tx_lfsr_enable window was not 2 cycles")

  covr_write_window_x8 :
  cover property (write_window_len(lane_mode[1], 4));
  asrt_write_window_x8 :
  assert property (write_window_len(lane_mode[1], 4))
  else
    `uvm_error("SVA_INT_CTRL",
               "TX-INT-02/03: x8 fifo_wr_en / o_tx_lfsr_enable window was not 4 cycles")

  covr_write_window_x4 :
  cover property (write_window_len(lane_mode[0], 8));
  asrt_write_window_x4 :
  assert property (write_window_len(lane_mode[0], 8))
  else
    `uvm_error("SVA_INT_CTRL",
               "TX-INT-02/03: x4 fifo_wr_en / o_tx_lfsr_enable window was not 8 cycles")

  // TX-INT-04: Controller datapath selects in ACTIVE
  covr_lfsr_in_active :
  cover property (lfsr_in_active);
  asrt_lfsr_in_active :
  assert property (lfsr_in_active)
  else
    `uvm_error("SVA_INT_CTRL",
               "TX-INT-04: In ACTIVE, expected o_tx_lfsr_train=0, o_data_pattern_type=1, o_pattern_type=2'b11")

  // TX-INT-05: Known zero values after reset
  covr_reset_values :
  cover property (reset_values);
  asrt_reset_values :
  assert property (reset_values)
  else
    `uvm_error("SVA_INT_CTRL",
               "TX-INT-05: o_tx_lfsr_enable or fifo_wr_en was not 16'h0000 after reset")

endmodule
module tx_rdi_b2l_sva (
    input logic        i_clk_l,
    input logic        i_reset,
    input logic [ 2:0] i_lane_map_code,
    input logic [ 4:0] decoding,
    input logic        x8_mode,
    input logic        x4_mode,
    input logic [63:0] reg_x16_out    [15:0],
    input logic [63:0] reg_x8_out     [ 7:0],
    input logic [63:0] reg_x4_out     [ 3:0],
    input logic [63:0] lane_out       [15:0]
);

  import uvm_pkg::*;
  import ltsm_shared_pkg::*;

  wire [2:0] lane_decode_sel = {
    !i_lane_map_code[2] && (!(i_lane_map_code[1] ^ i_lane_map_code[0])),
    !i_lane_map_code[2] && ((i_lane_map_code[1] ^ i_lane_map_code[0])),
    i_lane_map_code[2] && (!i_lane_map_code[1])
  };
  localparam [4:0] lane_decode[2:0] = '{5'b00100, 5'b10010, 5'b01001};


  property b2l_lane_decode(mode);
    @(posedge i_clk_l) disable iff(i_reset ) lane_decode_sel[mode] |-> decoding===lane_decode[mode];
  endproperty

  property b2l_lane_output(index);
  @(posedge i_clk_l) disable iff(i_reset )  
  case({x8_mode,x4_mode})
  2'b00:lane_out[index]===reg_x16_out[index];
  2'b10:lane_out[index]===reg_x8_out[index%8];
  2'b01:lane_out[index]===reg_x4_out[index%4];
  default:1'b0;
  endcase
    endproperty

  // TX-INT-06: B2L lane map decode
  covr_b2l_decode_x16 :
  cover property (b2l_lane_decode(2));
  asrt_b2l_decode_x16 :
  assert property (b2l_lane_decode(2))
  else
    `uvm_error("SVA_INT_B2L",
               $sformatf("TX-INT-06: x16 code %3b decoded to %5b (expected 5'b00100)",
                         $sampled(i_lane_map_code), $sampled(decoding)))

  covr_b2l_decode_x8 :
  cover property (b2l_lane_decode(1));
  asrt_b2l_decode_x8 :
  assert property (b2l_lane_decode(1))
  else
    `uvm_error("SVA_INT_B2L",
               $sformatf("TX-INT-06: x8 code %3b decoded to %5b (expected 5'b10010)",
                         $sampled(i_lane_map_code), $sampled(decoding)))

  covr_b2l_decode_x4 :
  cover property (b2l_lane_decode(0));
  asrt_b2l_decode_x4 :
  assert property (b2l_lane_decode(0))
  else
    `uvm_error("SVA_INT_B2L",
               $sformatf("TX-INT-06: x4 code %3b decoded to %5b (expected 5'b01001)",
                         $sampled(i_lane_map_code), $sampled(decoding)))

  // TX-INT-10: B2L lane outputs and output mux (all 16 lanes)
  generate
    for (genvar i = 0; i < 16; i++) begin : gen_b2l_lane_out
      covr_b2l_lane_output :
      cover property (b2l_lane_output(i));
      asrt_b2l_lane_output :
      assert property (b2l_lane_output(i))
      else
        `uvm_error("SVA_INT_B2L",
                   $sformatf("TX-INT-10: lane_out[%0d] mismatch or illegal mux sel {x8,x4}=%2b",
                             i, {$sampled(x8_mode), $sampled(x4_mode)}))
    end
  endgenerate

endmodule

module tx_b2l_sr_sva #(
    parameter int INPUT_WIDTH = 128
) (
    input logic                   clk,
    input logic                   rst,
    input logic [INPUT_WIDTH-1:0] data_in,
    input logic                   data_in_valid,
    input logic [           63:0] data_out,
    input logic                   b2l_ready
);

  import uvm_pkg::*;

  localparam int OUTPUT_WIDTH = 64;
  localparam int NUM_STAGES   = INPUT_WIDTH / OUTPUT_WIDTH;

  // TX-INT-07: b2l_ready stays low for NUM_STAGES cycles after a load, then returns high
  property sr_ready_window;
    @(posedge clk) disable iff (rst)
    (b2l_ready && data_in_valid) |=> (!b2l_ready)[*NUM_STAGES] ##1 b2l_ready;
  endproperty

  // TX-INT-07: Each 64-bit word of the loaded data_in appears on data_out in order
  property sr_word_release(stage);
    logic [INPUT_WIDTH-1:0] captured_data;
    @(posedge clk) disable iff (rst)
    (b2l_ready && data_in_valid, captured_data = data_in)
      |-> ##(stage + 1) (data_out === captured_data[stage*OUTPUT_WIDTH +: OUTPUT_WIDTH]);
  endproperty

  covr_sr_ready_window :
  cover property (sr_ready_window);
  asrt_sr_ready_window :
  assert property (sr_ready_window)
  else
    `uvm_error("SVA_INT_B2L_SR",
               $sformatf("TX-INT-07: b2l_ready was not low for %0d cycles after load", NUM_STAGES))

  generate
    for (genvar s = 0; s < NUM_STAGES; s++) begin : gen_sr_stage
      covr_sr_word_release :
      cover property (sr_word_release(s));
      asrt_sr_word_release :
      assert property (sr_word_release(s))
      else
        `uvm_error("SVA_INT_B2L_SR",
                   $sformatf("TX-INT-07: stage %0d/%0d data_out mismatch after load",
                             s, NUM_STAGES))
    end
  endgenerate
 
endmodule
