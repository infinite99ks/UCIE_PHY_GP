// UCIe Module optimizes Vref on its Valid Receiver by adjusting Receiver reference voltage and 
// performing one or more Receiver-initiated Data-to-Clock point tests 
class ltsm_mbtrain_val_data_vref_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_val_data_vref_seq)

  rand int unsigned       num_sweeps; // number of Vref point tests to perform (1-4)
  rand ltsm_map_encodings_e map_code;

  function new(string name = "ltsm_mbtrain_datavref_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_VALVREF,ENC_MBTRAIN_DATAVREF};
    
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();

      send_enc(target_enc);

      repeat (num_sweeps) begin
        send_enc(ENC_RX_EYE_LFSR_CLEAR);
        send_enc(ENC_RX_EYE_PAT_GEN);
      end
    end

    send_enc(ENC_MBTRAIN_SPEEDIDLE);
  endtask
endclass