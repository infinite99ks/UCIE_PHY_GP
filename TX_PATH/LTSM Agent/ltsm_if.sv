`include "CYCLE.sv"
`define Tdrive_ltsm #(0.2*(`CYCLE_16G * 64))
interface ltsm_if(input logic i_clk_l);
    import ltsm_shared_pkg::*;
    logic reset;
    ltsm_encodings_e i_tx_encoding;
    ltsm_map_encodings_e i_lane_map_code;
    logic i_halfrate;
    logic o_tx_done;

    clocking driver_cb @(posedge i_clk_l);
        default input #1step output `Tdrive_ltsm; 
        output reset, i_tx_encoding, i_lane_map_code, i_halfrate;
        input o_tx_done;
    endclocking

    clocking monitor_cb @(posedge i_clk_l);
        default input #1step;
        input reset, i_tx_encoding, i_lane_map_code, i_halfrate,o_tx_done;
    endclocking
    
endinterface 