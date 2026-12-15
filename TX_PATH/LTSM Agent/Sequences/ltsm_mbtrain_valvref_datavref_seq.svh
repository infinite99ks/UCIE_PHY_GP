class ltsm_mbtrain_valvref_datavref_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_valvref_datavref_seq)

  function new(string name = "ltsm_mbtrain_valvref_datavref_speedidle_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_VALVREF,ENC_VALVREF_END_HND,ENC_MBTRAIN_DATAVREF,ENC_DATAVREF_END_HND};
     `uvm_info(get_type_name(), "Running MBTRAIN.VALVREF sequence and MBTRAIN.DATAVREF sequences", UVM_MEDIUM)
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
       `uvm_info(get_type_name(),
         $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);
      rand_sweeps ();
      else if (target_enc == ENC_MBTRAIN_VALVREF || target_enc==ENC_MBTRAIN_DATAVREF)begin
        repeat (num_sweeps) begin
          ltsm_encodings_e rx_pt_q[$] = rx_point_tests_q;
                while(rx_pt_q.size() > 0) begin
                 send_enc(rx_pt_q.pop_front());
                end
        end
      end
    end
  endtask
endclass