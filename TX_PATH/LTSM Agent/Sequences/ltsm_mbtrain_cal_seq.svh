class ltsm_mbtrain_cal_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_cal_seq)

  function new (string name = "ltsm_mbtrain_cal_seq");
    super.new(name);
  endfunction

 task body();

    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_TXSELFCAL,ENC_MBTRAIN_RXCLKCAL};
    
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      send_enc(target_enc);
    end
    
  endtask
endclass