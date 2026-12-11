class ltsm_sbinit_to_mbinit_repairval_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_sbinit_to_mbinit_repairval_seq)

  function new(string name = "ltsm_sbinit_to_mbinit_repairval_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {
      ENC_SBINIT,
      ENC_MBINIT_PARAM,
      ENC_MBINIT_CAL,
      ENC_MBINIT_REPAIRCLK,
      ENC_MBINIT_REPAIRCLK_PAT_GEN,
      ENC_MBINIT_REPAIRVAL,
      ENC_MBINIT_REPAIRVAL_PAT_GEN
      // ENC_MBINIT_REVERSAL,
      // ENC_MBINIT_REVERSAL_PER_LANE,
      // ENC_MBINIT_REVERSAL_APPLY,
      // ENC_MBINIT_REVERSAL_PER_LANE,
      // ENC_MBINIT_REPAIRMB,
      // ENC_TX_EYE_LFSR_CLEAR,
      // ENC_TX_EYE_PAT_GEN,
      // ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,
      // ENC_TX_EYE_LFSR_CLEAR,
      // ENC_TX_EYE_PAT_GEN
    };

    `uvm_info(get_type_name(), "Running SBINIT through MBINIT.REPAIRVAL sequence", UVM_MEDIUM)

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      send_enc(target_enc);
    end
  endtask
endclass