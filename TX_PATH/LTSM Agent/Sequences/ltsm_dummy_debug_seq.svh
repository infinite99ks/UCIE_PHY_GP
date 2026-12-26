// ---------------------------------------------------------------------------
// ltsm_dummy_debug_seq
// Short targeted sequence to verify link_monitor startup latency absorption,
// dummy transaction emission, posedge i_clk_l re-alignment, and LFSR word #1
// alignment in sb_comparator.
//
// Exercises 3 pattern-to-non-pattern transitions:
//   1. REPAIRVAL_PAT_GEN (fast path, 16 i_clk_l)  -> REPAIRVAL_RESULT/DONE
//   2. REVERSAL_PER_LANE (FIFO path, 32 i_clk_l)  -> REVERSAL_RESULT/DONE
//   3. MBTRAIN.DTC1 LFSR (FIFO+LFSR, 64 i_clk_l)  -> D2C_TX_RESULT / DTC1_END
// ---------------------------------------------------------------------------
class ltsm_dummy_debug_seq extends ltsm_base_sequence;
    `uvm_object_utils(ltsm_dummy_debug_seq)

    function new(string name = "ltsm_dummy_debug_seq");
        super.new(name);
    endfunction

    task body();
        ltsm_encodings_e enc_q[$] = {
            // 1) Fast pattern path (REPAIRVAL -> non-pattern)
            ENC_MBINIT_REPAIRVAL,
            ENC_MBINIT_REPAIRVAL_PAT_GEN,
            ENC_REPAIRVAL_RESULT_HND,
            ENC_REPAIRVAL_DONE_HND,

            // 2) FIFO pattern path (Per-Lane ID -> non-pattern)
            ENC_MBINIT_REVERSAL,
            ENC_REVERSAL_CLEAR_LOG_HND,
            ENC_MBINIT_REVERSAL_PER_LANE,
            ENC_REVERSAL_RESULT_HND,
            ENC_REVERSAL_DONE_HND,

            // 3) FIFO + LFSR pattern path (DTC1 TX Eye -> non-pattern)
            ENC_MBTRAIN_DTC1,
            ENC_D2C_TX_INIT_HND,
            ENC_TX_EYE_LFSR_CLEAR,
            ENC_TX_EYE_PAT_GEN,
            ENC_D2C_TX_RESULT_HND,
            ENC_D2C_TX_END_INIT_HND,
            ENC_DTC1_END_HND
        };

        `uvm_info(get_type_name(), "Starting ltsm_dummy_debug_seq", UVM_MEDIUM)

        foreach (enc_q[i]) begin
            `uvm_info(get_type_name(),
                      $sformatf("Driving encoding: %0s", enc_q[i].name()),
                      UVM_MEDIUM)
            send_enc(enc_q[i]);
        end

        `uvm_info(get_type_name(), "Finished ltsm_dummy_debug_seq", UVM_MEDIUM)
    endtask
endclass
