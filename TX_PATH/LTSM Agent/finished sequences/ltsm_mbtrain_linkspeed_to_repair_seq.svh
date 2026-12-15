class ltsm_mbtrain_linkspeed_to_repair_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_linkspeed_to_repair_seq)
  rand ltsm_map_encodings_e deg;
  constraints deg_c{
    deg inside{DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES};
  }
 function new(string name = "ltsm_mbtrain_linkspeed_to_repair_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {
    //-----LINKSPEED------
      ENC_MBTRAIN_LINKSPEED,
      ENC_LINKSPEED_ERROR_REQ,
      ENC_LINKSPEED_EXIT_REPAIR_HND,
    //-----MBTRAIN.REPAIR-----
      ENC_MBTRAIN_REPAIR,
      ENC_MBTRAIN_REPAIR_APPLY_DEGRADE,
      ENC_REPAIR_END_HND};

    `uvm_info(get_type_name(),"Starting MBTRAIN.LINKSPEED", UVM_MEDIUM)
     while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      
      `uvm_info(get_type_name(),
        $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);

      if(target_enc == ENC_MBTRAIN_LINKSPEED) begin
          ltsm_encodings_e tx_pt_q[$] = tx_point_tests_q;
                while(tx_pt_q.size() > 0) begin
                 send_enc(tx_pt_q.pop());
                end
        end
      if(target_enc==ENC_MBTRAIN_REPAIR)begin
        if(!deg.randomize())  `uvm_error("RAND", "randomize failed for i_lane_map_code")
          last_map_code= deg;
      end
      end
  endtask
endclass
