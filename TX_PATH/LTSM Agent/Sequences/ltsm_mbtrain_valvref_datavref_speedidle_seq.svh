class ltsm_mbtrain_valvref_datavref_speedidle_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_valvref_datavref_speedidle_seq)

  rand ltsm_map_encodings_e map_code;

  function new(string name = "ltsm_mbtrain_valvref_datavref_speedidle_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_VALVREF,ENC_MBTRAIN_DATAVREF};
     `uvm_info(get_type_name(), "Running MBTRAIN.VALVREF sequence and MBTRAIN.DATAVREF sequences", UVM_MEDIUM)
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();

       `uvm_info(get_type_name(),
         $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);
      rand_sweeps ();
      repeat (num_sweeps) begin
        send_enc(ENC_RX_EYE_LFSR_CLEAR);
        send_enc(ENC_RX_EYE_PAT_GEN);
      end
    end
      `uvm_info(get_type_name(), "Running MBTRAIN.SPEEDIDLE sequence", UVM_MEDIUM)
      send_enc(ENC_MBTRAIN_SPEEDIDLE);
  endtask
endclass