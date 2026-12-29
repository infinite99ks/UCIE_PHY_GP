//----------------------------------------------------------------------
// SBINIT Training Virtual Sequence (SBI_1..SBI_5, SBI_10, DF_10).
// - Command-driven sequence (`cmd_q`) that drives LTSM reset/init/timer
//   and raw phylink patterns (64b/63b alternating, constant 0s/1s, 32-UI
//   low gaps) across all SBINIT bring-up and fault scenarios.
// - Supports optional `phase_ps` and `ppm` offsets on incoming patterns.
// - Checked by `sbinit_sva` (`test_sbinit`).
//----------------------------------------------------------------------

`ifndef SBINIT_VSEQ_SVH
`define SBINIT_VSEQ_SVH

typedef enum {
    RESET,
    INIT_ON,
    INIT_OFF,
    SEND_PATTERN,     // 2x (64-bit 1010... + 32 UI low)
    SEND_64,          // 64-bit 1010... (gap_msg = 0)
    SEND_63,          // 63-bit 1010... (SBI_2: 127 total samples)
    SEND_63_REP,      // 63-bit 1010... + repeated last bit (SBI_2: bad sample 128)
    SEND_ZEROS_128,   // 128 constant 0s with clock running (SBI_2)
    SEND_ONES_128,    // 128 constant 1s with clock running (SBI_2)
    HOLD_32,          // 32 UI clock & data low
    PULSE_TIMER,      // i_timer_1ms pulse (SBI_4)
    WAIT_SHORT,       // 4 i_clk = 32 UI = half a TX burst (mid-burst in CYCLING for DF_10)
    WAIT_MID,         // 20 i_clk = 160 UI = ~2 bursts (mid EXTRA_ITERS)
    WAIT_LONG,        //60 i_clk = 480 UI = 5 full iterations
    WAIT_READY        // wait for o_sb_ready == 1
} sbinit_cmd_e;

class sbinit_vseq extends sb_base_vseq;
    `uvm_object_utils(sbinit_vseq)

    sbinit_cmd_e cmd_q[$];

    int unsigned reset_cycles   = 3;
    int unsigned wait_short_cyc = 4;
    int unsigned wait_mid_cyc   = 20;
    int unsigned wait_long_cyc  = 60;
    int unsigned ready_timeout  = 1000;
    int unsigned phase_ps       = 0;
    int          ppm            = 0;

    function new(string name = "sbinit_vseq");
        super.new(name);
    endfunction

    task body();
        super.body();
        foreach (cmd_q[i]) begin
            case (cmd_q[i])
                RESET:          send_ltsm(ltsm_seq_item::RESET,1'b0, ready_timeout, 1,reset_cycles);
                INIT_ON:        send_ltsm(ltsm_seq_item::SET_INIT_START, 1'b1);
                INIT_OFF:       send_ltsm(ltsm_seq_item::SET_INIT_START, 1'b0);
                SEND_PATTERN:   send_pattern();
                SEND_64:        send_alt_bits(64, 1'b0);
                SEND_63:        send_alt_bits(63, 1'b0);
                SEND_63_REP:    send_alt_bits(63, 1'b1);
                SEND_ZEROS_128: send_const_bits(128, 1'b0);
                SEND_ONES_128:  send_const_bits(128, 1'b1);
                HOLD_32:        send_hold_low(32);
                PULSE_TIMER:    send_ltsm(ltsm_seq_item::PULSE_TIMER);
                WAIT_SHORT:     send_ltsm(ltsm_seq_item::WAIT_CYCLES,1'b0, ready_timeout, wait_short_cyc);
                WAIT_MID:       send_ltsm(ltsm_seq_item::WAIT_CYCLES,1'b0, ready_timeout, wait_mid_cyc);
                WAIT_LONG:      send_ltsm(ltsm_seq_item::WAIT_CYCLES,1'b0, ready_timeout, wait_long_cyc);
                WAIT_READY:     send_ltsm(ltsm_seq_item::WAIT_READY,1'b0, ready_timeout);
            endcase
        end
    endtask

    task send_pattern();
        repeat (2) begin
            send_alt_bits(64, 1'b0);
            send_hold_low(32);
        end
    endtask

    task send_alt_bits(int unsigned n_bits, bit repeat_last);
        phylink_seq_item tr = phylink_seq_item::type_id::create("tr");
        start_item(tr, -1, phylink_sqr);
        tr.kind     = raw;
        tr.gap_msg  = 0;   //gap_msg is driven in HOLD_32
        tr.phase_ps = phase_ps;
        tr.ppm      = ppm;
        for (int i = 0; i < n_bits; i++)
            tr.raw_bits.push_back((i % 2) == 0);
        if (repeat_last)
            tr.raw_bits.push_back(tr.raw_bits[$]);
        finish_item(tr);
    endtask

    task send_const_bits(int unsigned n_bits, bit val);
        phylink_seq_item tr = phylink_seq_item::type_id::create("tr");
        start_item(tr, -1, phylink_sqr);
        tr.kind     = raw;
        tr.gap_msg  = 0;
        tr.phase_ps = phase_ps;
        tr.ppm      = ppm;
        for (int i = 0; i < n_bits; i++)
            tr.raw_bits.push_back(val);
        finish_item(tr);
    endtask

    task send_hold_low(int unsigned ui);
        phylink_seq_item tr = phylink_seq_item::type_id::create("tr");
        start_item(tr, -1, phylink_sqr);
        tr.kind     = raw;
        tr.gap_msg  = ui;
        tr.phase_ps = phase_ps;
        tr.ppm      = ppm;
        finish_item(tr);
    endtask
endclass

`endif