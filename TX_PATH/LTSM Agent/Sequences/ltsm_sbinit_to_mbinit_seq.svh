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

            if (target_enc==ENC_REVERSAL_RESULT_HND)begin
                if(do_reversal()) begin
                    send_enc(ENC_MBINIT_REVERSAL_APPLY);
                    send_enc(ENC_MBINIT_REVERSAL_PER_LANE);
                end
            end 
            
            if (target_enc ==ENC_MBINIT_REPAIRMB) begin
               ltsm_encodings_e before_deg_q[$] = tx_point_tests_q;

                while(before_deg_q.size() > 0) begin
                    send_enc(before_deg_q.pop_front());
                end

                if(do_deg()) begin
                   ltsm_encodings_e after_deq_q[$] = tx_point_tests_q;
                    rand_map_code();
                    send_enc(ENC_MBINIT_REPAIRMB_APPLY_DEGRADE);
                    while(after_deq_q.size() > 0) begin
                    send_enc(after_deq_q.pop_front());
                    end
                end

            end 
        end
    
    endtask
endclass