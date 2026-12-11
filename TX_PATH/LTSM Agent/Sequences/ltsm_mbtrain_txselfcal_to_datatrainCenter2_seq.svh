class ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq)

  function new (string name = "ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq");
    super.new(name);
  endfunction

 task body();

    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_TXSELFCAL,ENC_MBTRAIN_RXCLKCAL,
                                 ENC_MBTRAIN_VALTRAINCENTER,ENC_MBTRAIN_VALTRAINVREF,ENC_MBTRAIN_DTC1,
                                 ENC_MBTRAIN_DATATRAINVREF,ENC_MBTRAIN_RXDESKEW,ENC_MBTRAIN_DTC2};
    `uvm_info(get_type_name(), "Running MBTRAIN.TXSELFCAL sequence to MBTRAIN.DATATRAINCENTER2 sequences", UVM_MEDIUM)
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      
      `uvm_info(get_type_name(),
        $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);

      if(target_enc == ENC_MBTRAIN_VALTRAINCENTER||target_enc == ENC_MBTRAIN_DTC1 ||target_enc == ENC_MBTRAIN_DTC2 ) begin
        rand_sweeps ();
        repeat (num_sweeps) begin
          send_enc(ENC_TX_EYE_LFSR_CLEAR);
          send_enc(ENC_TX_EYE_PAT_GEN);
        end
      end
      else if (target_enc == ENC_MBTRAIN_VALTRAINVREF||target_enc == ENC_MBTRAIN_DATATRAINVREF||target_enc == ENC_MBTRAIN_RXDESKEW) begin
        rand_sweeps ();
        repeat (num_sweeps) begin
          send_enc(ENC_RX_EYE_LFSR_CLEAR);
          send_enc(ENC_RX_EYE_PAT_GEN);
        end
      end
    end
    
  endtask
endclass