interface phylink_bfm (
    input logic i_clk,
    input logic i_800MHz_clk,
    input logic i_reset
);
    timeunit 1ns;
    timeprecision 1fs;

    localparam realtime NOMINAL_UI = 1.25ns;

    // Partner TX -> DUT RX
    logic i_rx_sb_clk  = 1'b0;
    logic i_rx_sb_data = 1'b0;

    // DUT TX -> partner RX, plus DUT message status
    logic o_tx_sb_clk;
    logic o_tx_sb_data;
    logic o_sb_cur_msg_done;

    realtime rx_ui = NOMINAL_UI;
    bit rx_timing_initialized = 1'b0;

    task drive_bits(input bit bits[],
                input int unsigned phase_ps = 0,
                input int ppm = 0);
        if (bits.size() == 0)
            return;

        if (!rx_timing_initialized) begin
            rx_ui = NOMINAL_UI / (1.0 + ppm / 1_000_000.0);
            
            @(posedge i_800MHz_clk);
            if (phase_ps != 0)
            #(phase_ps * 1ps);
            
            rx_timing_initialized = 1'b1;
    end

    foreach (bits[i]) begin
        i_rx_sb_data = bits[i];
        i_rx_sb_clk  = 1'b1;
        #(rx_ui / 2);

        i_rx_sb_clk = 1'b0;
        #(rx_ui / 2);
    end

    i_rx_sb_data = 1'b0;
    
    endtask

    task idle(input int unsigned ui);
        i_rx_sb_clk  = 1'b0;
        i_rx_sb_data = 1'b0;
        if (ui > 0)
            #(ui * rx_ui);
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