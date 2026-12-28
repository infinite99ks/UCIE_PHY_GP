`include "uvm_macros.svh"

module sbinit_sva (
    input logic i_clk,
    input logic i_800MHz_clk,
    input logic i_reset,
    input logic i_sb_init_start,
    input logic i_timer_1ms,
    input logic o_sb_ready,
    input logic i_rx_sb_clk,
    input logic i_rx_sb_data,
    input logic o_tx_sb_clk,
    input logic o_tx_sb_data,
    input logic o_sb_cur_msg_done
);
    timeunit 1ns;
    timeprecision 1fs;

    import uvm_pkg::*;

    localparam realtime NOMINAL_UI = 1.25ns;
    localparam realtime UI_Margin  = 0.05ns;

    // SBI_10 timing constants 1 UI = 1.25 ns
    // Floating-point $realtime subtraction can suffer tiny binary rounding errors
    // (1.24999999 instead of 1.25) so == can falsely fail.
    // UI_Margin is a +/-4% margin preventing rounding false failures (testbench only not a spec value)

    //Counter to detect pattern on rx
    int unsigned rx_ui_cnt = 0;
    logic rx_prev_bit = 1'b0;
    bit rx_valid = 1'b0;

    always@(negedge i_rx_sb_clk or posedge i_reset or negedge i_sb_init_start) begin
        if (i_reset || !i_sb_init_start) begin
            rx_ui_cnt   <= 0;
            rx_prev_bit <= 1'b0;
            rx_valid    <= 1'b0;
        end
        else begin
            if (rx_ui_cnt == 0) begin
                rx_ui_cnt  <= 1;
                rx_prev_bit <= i_rx_sb_data;
            end 
            else if (i_rx_sb_data !== rx_prev_bit) begin
                rx_ui_cnt <= rx_ui_cnt + 1;
                rx_prev_bit <= i_rx_sb_data;
                if (rx_ui_cnt + 1 >= 128)
                rx_valid <= 1'b1;
            end
            else begin
                rx_ui_cnt <= 1;
                rx_prev_bit <= i_rx_sb_data;
            end
        end
    end

    //Counter for tx ui and extra iters
    int unsigned tx_ui_cnt = 0;
    int unsigned tx_extra_iters = 0;

    always @(negedge o_tx_sb_clk or posedge i_reset or negedge i_sb_init_start) begin
        if (i_reset || !i_sb_init_start) begin
            tx_ui_cnt      <= 0;
            tx_extra_iters <= 0;
        end 
        else if (!o_sb_ready) begin
            if (tx_ui_cnt == 63) begin
                tx_ui_cnt <= 0;
                if (rx_valid)
                    tx_extra_iters <= tx_extra_iters + 1;
            end 
            else begin
                tx_ui_cnt <= tx_ui_cnt + 1;
            end
        end
    end

    // SBI_4: Tracks 1ms ON/OFF and counts idle TX clock cycles during OFF
    bit prev_timer_1ms = 1'b0;
    bit sbi4_on_off = 1'b0; // 0 = ON (transmitting), 1 = OFF (quiet)
    int unsigned sbi4_quiet_cycles = 0;

    always @(posedge i_clk or posedge i_reset) begin
        if (i_reset || !i_sb_init_start || o_sb_ready) begin
            sbi4_on_off <= 1'b0;
            sbi4_quiet_cycles <= 0;
            prev_timer_1ms <= 1'b0;
        end else begin
            prev_timer_1ms <= i_timer_1ms;
            if (i_timer_1ms && !prev_timer_1ms) begin
                sbi4_on_off  <= ~sbi4_on_off;
                sbi4_quiet_cycles <= 0;
            end else if (sbi4_on_off && !o_tx_sb_clk && !o_tx_sb_data) begin
                sbi4_quiet_cycles <= sbi4_quiet_cycles + 1;
            end
        end
    end

    // Tracks whether i_sb_init_start went low since the last i_reset (Bug #3 vs Bug #2)
    bit init_off_seen = 1'b0;
    always @(posedge i_reset or negedge i_sb_init_start) begin
        if (i_reset)
            init_off_seen <= 1'b0;
        else
            init_off_seen <= 1'b1;
    end

    //SBI_1
    property Property_SBI1_tx_64_on_32_off;
        @(negedge i_800MHz_clk) disable iff (i_reset || !i_sb_init_start || o_sb_ready)
        $rose(o_tx_sb_clk) |-> (o_tx_sb_clk)[*64] ##1 (!o_tx_sb_clk && !o_tx_sb_data)[*32];
    endproperty
    a_Property_SBI1_tx_64_on_32_off: assert property (Property_SBI1_tx_64_on_32_off)
        else `uvm_error("SBINIT_SVA", "SBI_1 FAILED: TX did not hold 64-UI active + 32-UI low")

    property Property_SBI1_tx_alternating;
        @(negedge o_tx_sb_clk) disable iff (i_reset || !i_sb_init_start || o_sb_ready)
        (tx_ui_cnt > 0 && tx_ui_cnt < 64) |-> (o_tx_sb_data !== $past(o_tx_sb_data));
    endproperty
    a_Property_SBI1_tx_alternating: assert property (Property_SBI1_tx_alternating)
        else `uvm_error("SBINIT_SVA", "SBI_1 FAILED: TX data did not alternate during 64-UI burst")


    //SBI_2
    property Property_SBI_2;
        @(posedge i_clk) disable iff (i_reset)
        $rose(o_sb_ready) |-> rx_valid;
    endproperty
    a_Property_SBI_2: assert property (Property_SBI_2)
        else if (init_off_seen)
            `uvm_error("SBINIT_SVA", "SBI_2_DEAD_CODE FAILED (Bug #3): o_sb_ready rose after INIT_OFF->INIT_ON restart with no new pattern")
        else
            `uvm_error("SBINIT_SVA", "SBI_2 FAILED (Bug #2): o_sb_ready rose but no valid 128-UI RX pattern detected")

    //SBI_3
    property Property_SBI_3;
        @(posedge i_clk) disable iff (i_reset)
        $rose(o_sb_ready) |-> (tx_extra_iters inside {4, 5});
    endproperty
    a_Property_SBI_3: assert property (Property_SBI_3)
        else `uvm_error("SBINIT_SVA", $sformatf("SBI_3 FAILED: o_sb_ready rose after only %0d extra TX iterations (expected 4 or 5)",tx_extra_iters))

    //SBI_4
    property Property_SBI_4;
        @(posedge i_clk) disable iff (i_reset || !i_sb_init_start || o_sb_ready)
        ($rose(i_timer_1ms) && sbi4_on_off) |-> (sbi4_quiet_cycles > 0);
    endproperty
    a_Property_SBI_4: assert property (Property_SBI_4)
        else `uvm_error("SBINIT_SVA", "SBI_4 FAILED: TX didn't stay low during 1ms OFF window")

    // SBI_5 Case 1: TX pins stay low during reset
    property Property_SBI_5_reset;
        @(negedge i_800MHz_clk)
        i_reset |-> (!o_tx_sb_clk && !o_tx_sb_data);
    endproperty
    a_Property_SBI_5_reset: assert property (Property_SBI_5_reset)
        else `uvm_error("SBINIT_SVA", "SBI_5 Case 1 FAILED: TX pins not low during i_reset")

    //SBI_5 Case 2: TX pins stay low after SBINIT DONE)
    property Property_SBI_5_sbinit_done;
        @(negedge i_800MHz_clk) disable iff (i_reset)
        (i_sb_init_start && o_sb_ready) |-> (!o_tx_sb_clk && !o_tx_sb_data);
    endproperty
    a_Property_SBI_5_sbinit_done: assert property (Property_SBI_5_sbinit_done)
        else `uvm_error("SBINIT_SVA", "SBI_5 Case 2 FAILED: TX activity detected while o_sb_ready=1 in SBINIT")

    // SBI_5 Case 3: In message mode, TX pins stay low while local TX is idle
    property Property_SBI_5_msg_idle;
        @(negedge i_800MHz_clk) disable iff (i_reset)
        (!i_sb_init_start && o_sb_cur_msg_done) |-> (!o_tx_sb_clk && !o_tx_sb_data);
    endproperty
    a_Property_SBI_5_msg_idle: assert property (Property_SBI_5_msg_idle)
        else `uvm_error("SBINIT_SVA", "SBI_5 Case 3 FAILED: TX pins active while TX idle in message mode")

    //SBI_10
    property Property_SBI_10;
        realtime t_prev;
        @(negedge o_tx_sb_clk) disable iff (i_reset || !i_sb_init_start || o_sb_ready)
        (tx_ui_cnt < 63, t_prev = $realtime) |=>(($realtime - t_prev) >= (NOMINAL_UI - UI_Margin) 
        &&($realtime - t_prev) <= (NOMINAL_UI + UI_Margin));
    endproperty
    a_Property_SBI_10: assert property (Property_SBI_10)
        else `uvm_error("SBINIT_SVA", "SBI_10 FAILED: TX UI period isn't 1.25ns (800 MT/s) spec")


    //DF_10
    always_comb begin
        a_DF_10: assert final (i_reset !== 1'b1 || o_sb_ready === 1'b0)
            else $error("DF_10 FAILED: o_sb_ready not cleared during i_reset");
    end

endmodule