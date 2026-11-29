interface ltsm_bfm (
    input logic i_clk,
    input logic i_800MHz_clk
);
    timeunit 1ns;
    timeprecision 1ps;

    // TB -> DUT
    logic i_reset         = 1'b0;
    logic i_sb_init_start = 1'b0;
    logic i_timer_1ms     = 1'b0;

    // DUT -> TB
    logic o_sb_ready;

    task assert_reset(input int unsigned cycles);
        // TODO: Generate a 0 -> 1 reset edge, hold for cycles, then release.
    endtask

    task set_init_start(input bit enable);
        // TODO: Drive i_sb_init_start.
        // 1 selects training mode. 0 selects message mode.
    endtask

    task pulse_timer();
        // TODO: Hold i_timer_1ms high across two rising edges of i_clk,
        // then return it low. One call generates one timer event.
    endtask

    task wait_ready();
        // TODO: Wait for o_sb_ready to go high.
    endtask

    modport driver_mp (
        input i_clk, i_800MHz_clk, o_sb_ready,
        import assert_reset, set_init_start, pulse_timer, wait_ready
    );

    modport monitor_mp (
        input i_clk, i_800MHz_clk, i_reset,
              i_sb_init_start, i_timer_1ms, o_sb_ready
    );

endinterface