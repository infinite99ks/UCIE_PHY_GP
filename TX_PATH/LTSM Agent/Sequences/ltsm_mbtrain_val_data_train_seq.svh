class ltsm_mbtrain_val_data_train_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbtrain_val_data_train_seq)

    rand int unsigned       num_sweeps; // number of point tests to perform (1-4)

    function new(string name = "ltsm_mbtrain_val_data_train_seq");
        super.new(name);
    endfunction 
  
  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr;
    ltsm_seq_item rsp;
    bit tx_flag=0;
    `uvm_info(get_type_name(),$sformatf("Starting %s seq: ",enc.name()), UVM_MEDIUM)
    tr = ltsm_seq_item::type_id::create("tr");
    
    while (!tx_flag)begin
    start_item(tr);
    if (!tr.randomize() with {
      tr.i_tx_encoding   == enc;
    }) begin
      `uvm_fatal(get_type_name(),
        $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_MEDIUM)
    finish_item(tr);
    get_response(rsp);
    if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
  endtask
  
  task do_item();
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_VALTRAINCENTER,ENC_MBTRAIN_VALTRAINVREF,ENC_MBTRAIN_DTC1,ENC_MBTRAIN_DATATRAINVREF,ENC_MBTRAIN_RXDESKEW,ENC_MBTRAIN_DTC2};

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      `uvm_info(get_type_name(),$sformatf("Starting %s seq: ",target_enc.name()), UVM_MEDIUM)
      if(target_enc == ENC_MBTRAIN_VALTRAINCENTER||target_enc == ENC_MBTRAIN_DTC1 ||target_enc == ENC_MBTRAIN_DTC2 ) begin
        send_enc(target_enc);
        repeat (num_sweeps) begin
          send_enc(ENC_TX_EYE_LFSR_CLEAR);
          send_enc(ENC_TX_EYE_PAT_GEN);
        end
      end
      else if (target_enc == ENC_MBTRAIN_VALTRAINVREF||target_enc == ENC_MBTRAIN_DATATRAINVREF||target_enc == ENC_MBTRAIN_RXDESKEW) begin
        send_enc(target_enc);
        repeat (num_sweeps) begin
          send_enc(ENC_RX_EYE_LFSR_CLEAR);
          send_enc(ENC_RX_EYE_PAT_GEN);
        end
      end
    end
  endtask

  task body();
    `uvm_info(get_type_name(),
      $sformatf("Running MBTRAIN training substates with number_of_sweeps=%0d",
                num_sweeps),
      UVM_MEDIUM)
    do_item();
    
  endtask

endclass