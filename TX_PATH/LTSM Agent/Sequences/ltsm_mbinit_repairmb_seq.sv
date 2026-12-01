//MBINIT Remaining sub-states
//--------------- MBINIT.REPAIR ----------------
class ltsm_mbinit_repairmb_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbinit_repairmb_seq)
   
   rand ltsm_map_encodings_e map_code; // what if i need to create different sequences for different map codes? I can create a sequence for each map code and then call them from the test.

  function new (string name = "ltsm_sequence");
    super.new(name);
  endfunction

  task body;
    ltsm_seq_item tr = ltsm_seq_item::type_id::create("tr");
    //---------------------------------
    `uvm_info("body", "about to do do_item", UVM_FULL)
    //repeat(100) 
    do_item(tr);
  endtask

 task do_item (ltsm_seq_item tr);
    `uvm_info("do_item", "executing", UVM_FULL)
    // MBINIT.REPAIR: pre-degrade eye pattern -> apply degrade -> post-degrade eye pattern
    ltsm_encodings_e enc_q[$] = {ENC_MBINIT_REPAIRMB,ENC_TX_EYE_PAT_GEN, ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,ENC_TX_EYE_PAT_GEN};
      start_item(tr);
    while (enc_q.size()>0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
        start_item(tr);
      if (!(tr.randomize() with {tr.reset==1'b0; tr.i_tx_encoding== target_enc; tr.i_lane_map_code == map_code;}))
          `uvm_fatal("ltsm_mbinit_repairmb_seq", $sformatf("Sequence randomization failed for encoding %0s", target_enc.name()))
      `uvm_info("do_item", tr.input2string(), UVM_FULL)
      finish_item(tr);
    end
  endtask
   
    
  
endclass