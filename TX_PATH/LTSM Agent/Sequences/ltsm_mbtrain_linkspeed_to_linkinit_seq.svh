// ---------------------------------------------------------------------------
// ltsm_mbtrain_linkspeed_to_linkinit_seq
// Normal LINKSPEED pass path into LINKINIT:
// MBTRAIN.LINKSPEED (with TX point tests) -> LINKSPEED_DONE_HND
// -> LINKINIT -> LP_WAKE_REQ_HND -> STATE_REQ_HND (ready for ACTIVE).
// ---------------------------------------------------------------------------
class ltsm_mbtrain_linkspeed_to_linkinit_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_linkspeed_to_linkinit_seq)
  function new(string name = "ltsm_mbtrain_linkspeed_to_linkinit_seq");
    super.new(name);
  endfunction
  task body();
       ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_LINKSPEED,ENC_LINKSPEED_DONE_HND ,ENC_LINKINIT,ENC_LINKINIT_LP_WAKE_REQ_HND ,ENC_LINKINIT_STATE_REQ_HND};
    `uvm_info(get_type_name(),"Starting MBTRAIN.LINKSPEED", UVM_MEDIUM)

     while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      
      `uvm_info(get_type_name(),
        $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);

      // Run TX point-test pattern once during MBTRAIN.LINKSPEED before DONE_HND
      if(target_enc == ENC_MBTRAIN_LINKSPEED) begin
          ltsm_encodings_e tx_pt_q[$] = tx_point_tests_q;
                while(tx_pt_q.size() > 0) begin
                 send_enc(tx_pt_q.pop_front());
                end
        end
      end
  endtask
endclass