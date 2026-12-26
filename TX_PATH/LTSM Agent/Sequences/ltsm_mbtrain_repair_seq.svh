// ---------------------------------------------------------------------------
// ltsm_mbtrain_repair_seq
// Drives MBTRAIN.REPAIR -> APPLY_DEGRADE -> REPAIR_END_HND.
// Randomizes a valid MBTRAIN.REPAIR lane map (x16 or x8) before APPLY_DEGRADE
// so the DUT latches the new lane mask before re-entering MBTRAIN.TXSELFCAL.
// ---------------------------------------------------------------------------
class ltsm_mbtrain_repair_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_repair_seq)
  // rand ltsm_map_encodings_e deg;
  // constraint deg_c{
  //   deg inside{DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES};
  // }
 function new(string name = "ltsm_mbtrain_repair_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {
      ENC_MBTRAIN_REPAIR,
      ENC_MBTRAIN_REPAIR_APPLY_DEGRADE,
      ENC_REPAIR_END_HND};

    `uvm_info(get_type_name(),"Starting MBTRAIN.REPAIR", UVM_MEDIUM)

     while (enc_q.size() > 0) begin

      ltsm_encodings_e target_enc = enc_q.pop_front();
      `uvm_info(get_type_name(),$sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)

        // Randomize lane_map_code using the MBTRAIN.REPAIR constraint BEFORE
        // driving APPLY_DEGRADE so the DUT latches the new degraded lane mask.
        if (target_enc == ENC_MBTRAIN_REPAIR_APPLY_DEGRADE) begin
            rand_map_code(ENC_MBTRAIN_REPAIR_APPLY_DEGRADE);
        end
        send_enc(target_enc);
      end
    
  endtask
endclass
