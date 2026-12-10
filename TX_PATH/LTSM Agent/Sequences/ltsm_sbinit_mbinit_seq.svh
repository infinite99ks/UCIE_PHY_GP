class ltsm_sbinit_mbinit_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_sbinit_mbinit_seq)

  rand ltsm_map_encodings_e map_code;
  
  function new(string name = "ltsm_sbinit_mbinit_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {
      ENC_SBINIT,
      ENC_MBINIT_PARAM,
      ENC_MBINIT_CAL,
      ENC_MBINIT_REPAIRCLK,
      ENC_MBINIT_REPAIRCLK_PAT_GEN,
      ENC_MBINIT_REPAIRVAL,
      ENC_MBINIT_REPAIRVAL_PAT_GEN,
      ENC_MBINIT_REVERSAL,
      ENC_MBINIT_REVERSAL_PER_LANE,
      ENC_MBINIT_REVERSAL_APPLY,
      ENC_MBINIT_REVERSAL_PER_LANE
    };

    `uvm_info(get_type_name(), "Running SBINIT through MBINIT.REVERSAL sequence", UVM_MEDIUM)

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      ltsm_seq_item tr            = ltsm_seq_item::type_id::create("tr");
      ltsm_seq_item rsp;
      bit tx_flag=0;
      `uvm_info(get_type_name(),$sformatf("Starting %s seq: ",target_enc.name()), UVM_MEDIUM)
      while (!tx_flag)begin
      start_item(tr);
      if (!(tr.randomize() with {
        tr.i_tx_encoding   == target_enc;
        tr.i_lane_map_code == map_code;
      })) begin
        `uvm_fatal(get_type_name(),
          $sformatf("Randomization failed for encoding %0s", target_enc.name()))
      end
      `uvm_info(get_type_name(), tr.input2string(), UVM_FULL)
      finish_item(tr);
      get_response(rsp);
      if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
    end
  endtask
endclass