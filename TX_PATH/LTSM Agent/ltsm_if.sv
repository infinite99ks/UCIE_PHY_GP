interface ltsm_if;
    `include "CYCLE.sv"
    
    input i_clk_l;
    logic reset;
    logic [8:0] i_tx_encoding;
    logic [2:0] i_lane_map_code;
    logic i_halfrate;
    logic o_tx_done;

    clocking driver_cb @(posedge i_clk_l);
        default output #(0.2*(CYCLE)); 
        output reset, i_tx_encoding, i_lane_map_code, i_halfrate;
    endclocking

    clocking monitor_cb @(posedge i_clk_l);
        default input #1step;
        input reset, i_tx_encoding, i_lane_map_code, i_halfrate,o_tx_done;
    endclocking
    
endinterface 