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
        i_reset = 1'b1;
        repeat (cycles) @(posedge i_clk);
        @(negedge i_clk);
        i_reset <= 1'b0;
    endtask

    task set_init_start(input bit enable);
        i_sb_init_start <= enable;
    endtask

    task pulse_timer();
        @(negedge i_clk);
        i_timer_1ms = 1'b1;
        repeat (2) @(posedge i_clk);
        @(negedge i_clk);
        i_timer_1ms = 1'b0;
    endtask

    task wait_ready();
        wait (o_sb_ready === 1'b1);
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