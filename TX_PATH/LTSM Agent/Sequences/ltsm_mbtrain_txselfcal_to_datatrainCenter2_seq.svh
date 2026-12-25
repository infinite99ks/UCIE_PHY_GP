// ---------------------------------------------------------------------------
// ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq
// Drives the main MBTRAIN calibration & training chain:
// TXSELFCAL -> RXCLKCAL -> VALTRAINCENTER -> VALTRAINVREF -> DTC1
// -> DATATRAINVREF -> RXDESKEW -> DTC2, running TX/RX eye point-test sweeps
// on the corresponding training substates.
// ---------------------------------------------------------------------------
class ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq)

  function new (string name = "ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq");
    super.new(name);
  endfunction

 task body();
    ltsm_encodings_e enc_q[$] = {
    //-----MBTRAIN.TXSELFCAL-----
      ENC_MBTRAIN_TXSELFCAL,
      ENC_TXSELFCAL_END_HND,
    //-----MBTRAIN.RXCLKCAL-----
      ENC_MBTRAIN_RXCLKCAL,
      ENC_RXCLKCAL_CLK_SHIFT_OP,  
      ENC_RXCLKCAL_END_HND,
    //-----MBTRAIN.VALTRAINCENTER-----
      ENC_MBTRAIN_VALTRAINCENTER,
      ENC_VALTRAINCENTER_END_HND,
    //-----MBTRAIN.VALTRAINVREF-----
      ENC_MBTRAIN_VALTRAINVREF,
      ENC_VALTRAINVREF_END_HND ,
    //-----MBTRAIN.DATATRAINCENTER1------
      ENC_MBTRAIN_DTC1,
      ENC_DTC1_END_HND,
    //-----MBTRAIN.DATATRAINVREF-----
      ENC_MBTRAIN_DATATRAINVREF,
      ENC_DATATRAINVREF_END_HND ,
    //-----MBTRAIN.RXDESKEW-----
      ENC_MBTRAIN_RXDESKEW,
      ENC_RXDESKEW_EQ_PRESET_HND,
      ENC_RXDESKEW_DESKEW_OP,
      ENC_RXDESKEW_END_HND,
    //-----MBTRAIN.DATATRAINCENTER2
      ENC_MBTRAIN_DTC2,
      ENC_DTC2_END_HND};

    `uvm_info(get_type_name(), "Running MBTRAIN.TXSELFCAL sequence to MBTRAIN.DATATRAINCENTER2 sequences", UVM_MEDIUM)

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      
      `uvm_info(get_type_name(),
        $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);

      // Run TX eye point-test sweeps on TX-trained MBTRAIN substates
      if (target_enc inside {ENC_MBTRAIN_VALTRAINCENTER, ENC_MBTRAIN_DTC1, ENC_MBTRAIN_DTC2}) begin
        run_tx_point_tests();
      end
      // Run RX eye point-test sweeps on RX-trained MBTRAIN substates
      else if (target_enc inside {ENC_MBTRAIN_VALTRAINVREF, ENC_MBTRAIN_DATATRAINVREF, ENC_RXDESKEW_DESKEW_OP}) begin
        run_rx_point_tests();
      end
    end
  endtask
endclass