// ---------------------------------------------------------------------------
// ltsm_mbtrain_speedidle_seq
// Drives MBTRAIN.SPEEDIDLE -> SPEEDIDLE_END_HND (used on initial bring-up and
// on re-entry from LINKSPEED speed-degrade, PHYRETRAIN, or L1 exit).
// ---------------------------------------------------------------------------
class ltsm_mbtrain_speedidle_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_speedidle_seq)

  function new(string name = "ltsm_mbtrain_speedidle_seq");
    super.new(name);
  endfunction

  task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_SPEEDIDLE, ENC_SPEEDIDLE_END_HND};
     `uvm_info(get_type_name(), "Running MBTRAIN.SPEEDIDLE sequence", UVM_MEDIUM)
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();

       `uvm_info(get_type_name(),
         $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);
    end
  endtask
endclass