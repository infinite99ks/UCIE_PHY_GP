// ---------------------------------------------------------------------------
// ltsm_mbtrain_valvref_datavref_seq
// Drives MBTRAIN.VALVREF and MBTRAIN.DATAVREF, executing RX eye point-test
// sweeps (`run_rx_point_tests()`) in each state before its end handshake.
// ---------------------------------------------------------------------------
class ltsm_mbtrain_valvref_datavref_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_valvref_datavref_seq)

  function new(string name = "ltsm_mbtrain_valvref_datavref_seq");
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

      // Run RX eye point tests after entering VALVREF / DATAVREF (before END_HND)
      if (target_enc == ENC_MBTRAIN_VALVREF || target_enc==ENC_MBTRAIN_DATAVREF)begin
          run_rx_point_tests();
        end
      end
  endtask
endclass