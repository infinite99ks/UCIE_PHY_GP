class ltsm_trainerror_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_trainerror_seq)
  
  function new(string name = "ltsm_trainerror_seq");
    super.new(name);
  endfunction

  task send_enc(ltsm_encodings_e enc);
  `uvm_info(get_type_name(),
      $sformatf("Sending encoding: %0s (reset=%0b)", enc.name()), UVM_HIGH)
    ltsm_seq_item tr;
    tr = ltsm_seq_item::type_id::create("tr");
    ltsm_seq_item rsp;
    bit tx_flag=0;
    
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
    get_response(rsp);if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
  endtask

  task body();
    `uvm_info(get_type_name(),
      $sformatf("Running TRAINERROR: map_code=%0s ",map_code.name()), UVM_MEDIUM)
    send_enc(ENC_TRAINERROR);
    //to RESET (0x000)
    send_enc(ENC_RESET);
  endtask
endclass