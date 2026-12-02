class ltsm_mbtrain_linkspeed_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbtrain_linkspeed_seq)

  rand bit exit_to_speedidle;
  rand unsigned int num_sweeps; 

  function new(string name = "ltsm_mbtrain_linkspeed_seq");
    super.new(name);
  endfunction
  
  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr;
    tr = ltsm_seq_item::type_id::create("tr");
    `uvm_info(get_type_name(),$sformatf("Starting %s seq: ",enc.name()), UVM_MEDIUM)
    start_item(tr);
    if (!tr.randomize() with {
      tr.i_tx_encoding   == enc;
    }) begin
      `uvm_fatal(get_type_name(),
        $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_MEDIUM)
    finish_item(tr);
  endtask
  
  task do_item();
    send_enc(ENC_MBTRAIN_LINKSPEED);
    repeat (num_sweeps) begin
      send_enc(ENC_TX_EYE_LFSR_CLEAR);
      send_enc(ENC_TX_EYE_PAT_GEN);
    end
    if (exit_to_speedidle) begin
      send_enc(ENC_MBTRAIN_SPEEDIDLE);
    end
  endtask

  task body();
   `uvm_info(get_type_name(), $sformatf("Running MBTRAIN.LINKSPEED with number_of_sweeps=%0d exit_to_speedidle=%0b", num_sweeps, exit_to_speedidle), UVM_MEDIUM)
    do_item();
  endtask

endclass