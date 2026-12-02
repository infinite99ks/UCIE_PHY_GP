class ltsm_trainerror_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_trainerror_seq)
  
  function new(string name = "ltsm_trainerror_seq");
    super.new(name);
  endfunction

  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr;
    tr = ltsm_seq_item::type_id::create("tr");

    `uvm_info(get_type_name(),
      $sformatf("Sending encoding: %0s (reset=%0b)", enc.name(), rst_val), UVM_HIGH)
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

  task body();
    `uvm_info(get_type_name(),
      $sformatf("Running TRAINERROR: map_code=%0s ",map_code.name()), UVM_MEDIUM)
    send_enc(ENC_TRAINERROR);
    //to RESET (0x000)
    send_enc(ENC_RESET);
  endtask
endclass