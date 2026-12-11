class ltsm_mbinit_repairmb_4_7_degApplied_seq extends ltsm_base_sequence;
    `uvm_object_utils(ltsm_mbinit_repairmb_4_7_degApplied_seq)

  function new(string name = "ltsm_mbinit_repairmb_4_7_degApplied_seq");
    super.new(name);
  endfunction
  
   task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBINIT_REPAIRMB, ENC_TX_EYE_LFSR_CLEAR,ENC_TX_EYE_PAT_GEN,ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,ENC_TX_EYE_LFSR_CLEAR,ENC_TX_EYE_PAT_GEN};
    `uvm_info(get_type_name(), "Running SBINIT through MBINIT.REPAIRMB with applying 4:7 degradation sequence", UVM_MEDIUM)

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      send_enc(target_enc,DEGRADE_TO_4_7_LANES);
    end
  endtask
endclass