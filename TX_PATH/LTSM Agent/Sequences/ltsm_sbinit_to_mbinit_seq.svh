// ---------------------------------------------------------------------------
// ltsm_sbinit_to_mbinit_seq
// Drives initial link bring-up from SBINIT through all MBINIT substates:
// SBINIT -> MBINIT.PARAM -> CAL -> REPAIRCLK -> REPAIRVAL -> REVERSAL -> REPAIRMB.
// - Optionally applies lane reversal in MBINIT.REVERSAL (`do_reversal()`).
// - Runs TX point tests in MBINIT.REPAIRMB, optionally degrades lanes (`do_deg()`),
//   and sets `train_error = 1` + exits early if `DEGRADE_NOT_POSSIBLE` is chosen.
// ---------------------------------------------------------------------------
class ltsm_sbinit_to_mbinit_seq extends ltsm_base_sequence;
    `uvm_object_utils(ltsm_sbinit_to_mbinit_seq)

    function new(string name = "ltsm_sbinit_to_mbinit_seq");
        super.new(name);
    endfunction
    
    task body();
    // ltsm_encodings_e before_deg_q[$] = tx_point_tests_q;
    // ltsm_encodings_e after_deq_q[$] = tx_point_tests_q;
    ltsm_encodings_e enc_q[$] = {
    // -----SBINIT-----
        ENC_SBINIT,
        ENC_SBINIT_OUT_OF_RESET,
        ENC_SBINIT_DONE_HND,
    // -----MBINIT.PARAM-----
        ENC_MBINIT_PARAM,
    // -----MBINIT.CAL-----
        ENC_MBINIT_CAL,
    // -----MBINIT.REPAIRCLK-----
        ENC_MBINIT_REPAIRCLK,
        ENC_MBINIT_REPAIRCLK_PAT_GEN,
        ENC_REPAIRCLK_RESULT_HND,  
        ENC_REPAIRCLK_DONE_HND, 
    // -----MBINIT.REPAIRVAL-----
        ENC_MBINIT_REPAIRVAL,
        ENC_MBINIT_REPAIRVAL_PAT_GEN,
        ENC_REPAIRVAL_RESULT_HND, 
        ENC_REPAIRVAL_DONE_HND,
    // -----MBINIT.REVERSAL-----
        ENC_MBINIT_REVERSAL,
        ENC_REVERSAL_CLEAR_LOG_HND,
        ENC_MBINIT_REVERSAL_PER_LANE,
        ENC_REVERSAL_RESULT_HND,
        ENC_REVERSAL_DONE_HND,
    // -----MBINIT.REPAIRMB-----
        ENC_MBINIT_REPAIRMB,
        ENC_REPAIRMB_DONE_HND };
        `uvm_info(get_type_name(), "Running SBINIT -> MBINIT Flow sequence", UVM_MEDIUM)


        while (enc_q.size() > 0) begin
        ltsm_encodings_e target_enc = enc_q.pop_front();

        `uvm_info(get_type_name(),
            $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
            send_enc(target_enc);

            // Optional lane reversal: apply reversal and re-send per-lane ID pattern
            if (target_enc==ENC_REVERSAL_RESULT_HND)begin
                if(do_reversal()) begin
                    send_enc(ENC_MBINIT_REVERSAL_APPLY);
                    send_enc(ENC_MBINIT_REVERSAL_PER_LANE);
                    send_enc(ENC_REVERSAL_RESULT_HND);
                end
            end 
            
            // MBINIT.REPAIRMB: run initial TX point tests, then optionally apply lane degrade
            if (target_enc ==ENC_MBINIT_REPAIRMB) begin
               ltsm_encodings_e before_deg_q[$] = tx_point_tests_q;

                while(before_deg_q.size() > 0) begin
                    send_enc(before_deg_q.pop_front());
                end

                if(do_deg()) begin
                    ltsm_encodings_e after_deg_q[$] = tx_point_tests_q;
                    // Randomize lane_map_code using the MBINIT.REPAIRMB constraint BEFORE
                    // driving APPLY_DEGRADE so the DUT latches the new degraded lane mask.
                    rand_map_code(ENC_MBINIT_REPAIRMB_APPLY_DEGRADE);
                    send_enc(ENC_MBINIT_REPAIRMB_APPLY_DEGRADE);
                    // If degradation is not possible (3'b000), abort to TRAINERROR
                    // instead of continuing into post-degrade point tests / MBTRAIN.
                    if (last_map_code == DEGRADE_NOT_POSSIBLE) begin
                        train_error = 1'b1;
                        return;
                    end
                    while(after_deg_q.size() > 0) begin
                        send_enc(after_deg_q.pop_front());
                    end
                end

            end 
        end
    
    endtask
endclass