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
        @(negedge i_clk);
        i_sb_init_start <= enable;
    endtask

    task pulse_timer();
        @(negedge i_clk);
        i_timer_1ms = 1'b1;
        repeat (2) @(posedge i_clk);
        @(negedge i_clk);
        i_timer_1ms = 1'b0;
    endtask

    task automatic wait_ready(output bit timed_out, input  int unsigned timeout_cycles = 1000);
        int unsigned cnt = 0;
        while (o_sb_ready !== 1'b1 && cnt < timeout_cycles) begin
        @(negedge i_clk);
        cnt++;
        end
        timed_out = (o_sb_ready !== 1'b1);
    endtask

    task automatic wait_cycles(input int unsigned cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    modport driver_mp (
        input i_clk, i_800MHz_clk, o_sb_ready,
        import assert_reset, set_init_start, pulse_timer, wait_ready,wait_cycles
    );

    // *Needs checking*.
    // Since we are driving via the tasks we got in the BFMs, we don't a clocking block for the the driver, only one is needed
    // for the monitor.
    clocking cb1 @(posedge i_clk);
        default input #1step;
        input o_sb_ready;
        input i_reset;
        input i_sb_init_start;
        input i_timer_1ms;
    endclocking

    // Now you're gonna ask, why is i_reset here again, async is the reason.
    modport monitor_mp (
        clocking cb1,
        input i_reset
    );


endinterface