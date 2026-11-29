interface phylink_bfm (
    input logic i_clk,
    input logic i_800MHz_clk,
    input logic i_reset
);
    timeunit 1ns;
    timeprecision 1fs;

    // Partner TX -> DUT RX
    logic i_rx_sb_clk  = 1'b0;
    logic i_rx_sb_data = 1'b0;

    // DUT TX -> partner RX, plus DUT message status
    logic o_tx_sb_clk;
    logic o_tx_sb_data;
    logic o_sb_cur_msg_done;

    task drive_bits(input bit bits[],
                    input int unsigned phase_ps = 0,
                    input int ppm = 0);
        //TODO
    endtask

    task idle(input int unsigned ui);
        // TODO: Hold i_rx_sb_clk and i_rx_sb_data low for ui bit periods.
    endtask

    modport driver_mp (
        input i_clk, i_800MHz_clk, i_reset,
        import drive_bits, idle
    );

    modport monitor_mp (
        input i_clk, i_800MHz_clk, i_reset,
              i_rx_sb_clk, i_rx_sb_data,
              o_tx_sb_clk, o_tx_sb_data, o_sb_cur_msg_done
    );

endinterface