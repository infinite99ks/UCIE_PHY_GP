class ltsm_mbtrain_cal_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbtrain_cal_seq)

  function new (string name = "ltsm_mbtrain_cal_seq");
    super.new(name);
  endfunction

 task body();
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_TXSELFCAL,ENC_MBTRAIN_RXCLKCAL};
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      ltsm_seq_item rsp;
      `uvm_info(get_type_name(), $sformatf("Running %s seq", target_enc.name()), UVM_MEDIUM)
        start_item(tr);
        if (!(tr.randomize() with {tr.i_tx_encoding== target_enc;}))
            `uvm_fatal("ltsm_mbtrain_cal_seq", $sformatf("Sequence randomization failed for encoding %0s", target_enc.name()))
        `uvm_info("ltsm_mbtrain_cal_seq", tr.input2string(), UVM_MEDIUM)
        finish_item(tr);
        get_response(rsp);
    end
  endtask
endclass