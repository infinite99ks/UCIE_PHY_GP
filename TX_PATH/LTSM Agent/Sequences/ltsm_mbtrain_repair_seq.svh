class ltsm_mbtrain_repair_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_repair_seq)
   
   rand ltsm_map_encodings_e map_code;
   rand bit                  exit_to_txselfcal;
    constraint default_cfg_c {
        map_code inside {DEGRADE_TO_0_7_LANES  ,
                                           DEGRADE_TO_8_15_LANES ,
                                           DEGRADE_TO_0_15_LANES ,
                                           DEGRADE_NOT_POSSIBLE };
        soft exit_to_txselfcal == (map_code != DEGRADE_NOT_POSSIBLE);
      }

  function new (string name = "ltsm_mbtrain_repair_seq");
    super.new(name);
  endfunction
 
 task do_item();
    ltsm_encodings_e next_enc;
    send_enc(ENC_MBTRAIN_REPAIR);
    send_enc(ENC_MBTRAIN_REPAIR_APPLY_DEGRADE);

    // Exit to MBTRAIN.TXSELFCAL (0x0D0) or TRAINERROR (0x040) if degrade not possible
    if ((map_code == DEGRADE_NOT_POSSIBLE) || !exit_to_txselfcal) begin
      next_enc = ENC_TRAINERROR;
    end
    else begin
      next_enc = ENC_MBTRAIN_TXSELFCAL;
    end
    send_enc(next_enc);
 endtask 
 
 task body();
    `uvm_info(get_type_name(),$sformatf("Starting MBTRAIN.REPAIR: map_code=%0s exit_to_txselfcal=%0b",map_code.name(), exit_to_txselfcal), UVM_MEDIUM)
     do_item();
  endtask
endclass
