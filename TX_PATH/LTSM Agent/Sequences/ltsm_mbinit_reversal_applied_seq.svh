class ltsm_mbinit_reversal_applied_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbinit_reversal_applied_seq)

  function new(string name = "ltsm_mbinit_reversal_applied_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBINIT_REVERSAL,ENC_REVERSAL_CLEAR_LOG_HND,ENC_MBINIT_REVERSAL_PER_LANE,ENC_REVERSAL_RESULT_HND,ENC_MBINIT_REVERSAL_APPLY,ENC_MBINIT_REVERSAL_PER_LANE, ENC_REVERSAL_DONE_HND};

    `uvm_info(get_type_name(), "Running MBINIT.REVERSAL sequence with applying reversal mode", UVM_MEDIUM)
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      send_enc(target_enc);
    end
  endtask
endclass