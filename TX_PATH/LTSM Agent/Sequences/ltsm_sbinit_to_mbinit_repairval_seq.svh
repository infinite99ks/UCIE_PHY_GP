class ltsm_sbinit_to_mbinit_repairval_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_sbinit_to_mbinit_repairval_seq)

  function new(string name = "ltsm_sbinit_to_mbinit_repairval_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {
      // -----SBINIT-----
        ENC_SBINIT,
        ENC_SBINIT_OUT_OF_RESET,
        ENC_SBINIT_DONE_HND,
      // -----MBINIT.PARAM-----
        ENC_MBINIT_PARAM,
        ENC_MBINIT_CAL,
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
        ENC_REPAIRVAL_DONE_HND
    };

    `uvm_info(get_type_name(), "Running SBINIT-> MBINIT.PARAM-> MBINIT.CAL ->  MBINIT.REPAIRVAL sequences", UVM_MEDIUM)

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
        `uvm_info(get_type_name(),$sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);
    end
  endtask
endclass