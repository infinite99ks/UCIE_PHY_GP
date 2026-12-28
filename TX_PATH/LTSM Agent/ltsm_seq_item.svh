class ltsm_seq_item extends uvm_sequence_item; 
  `uvm_object_utils(ltsm_seq_item)

    rand logic                reset;
    rand ltsm_encodings_e     i_tx_encoding;
    rand ltsm_map_encodings_e i_lane_map_code;
    rand half_rate_enable_e   i_halfrate;
    logic                     o_tx_done;
    static int unsigned idx = 0;
  function new (string name="ltsm_seq_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    ltsm_seq_item tr;
    if(!$cast(tr, rhs)) `uvm_fatal("ltsm_seq_item", "ILLEGAL do_copy() cast")
    super.do_copy(rhs);
    o_tx_done       = tr.o_tx_done;
    i_tx_encoding   = tr.i_tx_encoding;
    i_lane_map_code = tr.i_lane_map_code;
    i_halfrate      = tr.i_halfrate;
    reset           = tr.reset;
  endfunction

  function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    ltsm_seq_item tr;
    bit    eq;
    if(!$cast(tr, rhs)) `uvm_fatal("ltsm_seq_item", "ILLEGAL do_compare() cast")
    eq  = super.do_compare(rhs, comparer);
    eq &= (o_tx_done === tr.o_tx_done);
    return(eq);
  endfunction

  function bit do_deep_compare(uvm_object rhs, uvm_comparer comparer);
    ltsm_seq_item tr;
    bit    eq;
    if(!$cast(tr, rhs)) `uvm_fatal("ltsm_seq_item", "ILLEGAL do_deep_compare() cast")
    eq  = super.do_compare(rhs, comparer);
    eq &= ( o_tx_done === tr.o_tx_done &&
            i_tx_encoding === tr.i_tx_encoding &&
            i_lane_map_code === tr.i_lane_map_code &&
            i_halfrate === tr.i_halfrate &&
            reset === tr.reset);
    return(eq);
  endfunction

  function void do_print(uvm_printer printer);
    $display("\n\n\t\t*** print() and sprint() are not implemented ",
             "for this transaction type ***\n\n");
  endfunction

  virtual function string input2string();
    return($sformatf("i_tx_encoding=%s   i_lane_map_code=%s   i_halfrate=%s   reset=%b ",
                      i_tx_encoding.name(), i_lane_map_code.name(), i_halfrate.name(), reset));
  endfunction

  virtual function string output2string();
    return($sformatf("o_tx_done=%h", o_tx_done));
  endfunction

  virtual function string convert2string();
    return({input2string(), "  ", output2string()});
  endfunction

  //------------------------Constraints------------------------
  // Default to deasserted reset unless explicitly randomized or overridden
  constraint reset_c {soft reset == 1'b0; } 
  constraint RESET_STATE_c {
    (reset == 1'b1) -> (i_tx_encoding == ENC_RESET);
  }

  constraint REPAIRMB_MBTRAIN_REPAIR_APPLY_DEGRADE_c {
  if (i_tx_encoding == ENC_MBINIT_REPAIRMB_APPLY_DEGRADE) {
    soft i_lane_map_code dist {
      DEGRADE_TO_0_7_LANES  :/ 20,
      DEGRADE_TO_8_15_LANES :/ 20,
      DEGRADE_TO_0_15_LANES :/ 15,
      DEGRADE_TO_0_3_LANES  :/ 15,
      DEGRADE_TO_4_7_LANES  :/ 15,
      DEGRADE_NOT_POSSIBLE  :/ 15
    };
   } else if (i_tx_encoding == ENC_MBTRAIN_REPAIR_APPLY_DEGRADE) {
    soft i_lane_map_code dist {
      DEGRADE_TO_0_7_LANES  :/ 35,
      DEGRADE_TO_8_15_LANES :/ 35,
      DEGRADE_TO_0_15_LANES :/ 30
    };
   }
  }
  
  // Soft 50/50 default; sequences hold a fixed cur_halfrate per scenario via inline constraint
  constraint HALF_RATE_c {
    soft i_halfrate dist {
      DIFFERENTAIL_CLOCK :/ 50,
      QUADRATURE_CLOCK   :/ 50
    };
  }

  constraint LTSM_Encodings_c {
    i_tx_encoding inside {
        ENC_RESET                        ,
        // SBINIT
        ENC_SBINIT                       ,
        ENC_SBINIT_OUT_OF_RESET          , 
        ENC_SBINIT_DONE_HND              ,  

        // MBINIT 
        ENC_MBINIT_PARAM                 ,
        ENC_MBINIT_CAL                   ,

        ENC_MBINIT_REPAIRCLK             ,
        ENC_MBINIT_REPAIRCLK_PAT_GEN     ,
        ENC_REPAIRCLK_RESULT_HND         ,  
        ENC_REPAIRCLK_DONE_HND           , 

        ENC_MBINIT_REPAIRVAL             ,
        ENC_MBINIT_REPAIRVAL_PAT_GEN     , 
        ENC_REPAIRVAL_RESULT_HND         ,  
        ENC_REPAIRVAL_DONE_HND           ,  

        ENC_MBINIT_REVERSAL              ,
        ENC_REVERSAL_CLEAR_LOG_HND       ,
        ENC_MBINIT_REVERSAL_PER_LANE     ,
        ENC_REVERSAL_RESULT_HND          ,
        ENC_MBINIT_REVERSAL_APPLY        ,
        ENC_REVERSAL_DONE_HND            ,

        ENC_MBINIT_REPAIRMB              ,
        ENC_MBINIT_REPAIRMB_APPLY_DEGRADE,
        ENC_REPAIRMB_DONE_HND            ,

        ENC_MBTRAIN_VALVREF              ,
        ENC_VALVREF_END_HND              ,

        ENC_MBTRAIN_DATAVREF             ,
        ENC_DATAVREF_END_HND             ,
        
        ENC_MBTRAIN_DTC1                 ,
        ENC_DTC1_END_HND                 ,

        ENC_MBTRAIN_RXCLKCAL             ,
        ENC_RXCLKCAL_CLK_SHIFT_OP        ,  
        ENC_RXCLKCAL_END_HND             ,

        ENC_MBTRAIN_VALTRAINVREF         ,
        ENC_VALTRAINVREF_END_HND         , 

        ENC_MBTRAIN_RXDESKEW             ,
        ENC_RXDESKEW_EQ_PRESET_HND       ,
        ENC_RXDESKEW_DESKEW_OP           ,
        ENC_RXDESKEW_DATACENTER_HND      ,
        ENC_RXDESKEW_END_HND             ,
        ENC_RXDESKEW_TRAIN_ERROR_HND     ,

        ENC_MBTRAIN_DTC2                 ,
        ENC_DTC2_END_HND                 ,

        ENC_MBTRAIN_LINKSPEED            ,
        ENC_LINKSPEED_DONE_HND           ,
        ENC_LINKSPEED_ERROR_REQ          ,
        ENC_LINKSPEED_PHY_RETRAIN_HND    ,
        ENC_LINKSPEED_EXIT_REPAIR_HND    ,
        ENC_LINKSPEED_EXIT_SPEED_DEGRADE ,

        ENC_MBTRAIN_REPAIR               ,
        ENC_MBTRAIN_REPAIR_APPLY_DEGRADE ,
        ENC_REPAIR_END_HND               ,

        ENC_MBTRAIN_SPEEDIDLE            ,
        ENC_SPEEDIDLE_END_HND            ,

        ENC_MBTRAIN_TXSELFCAL            ,
        ENC_TXSELFCAL_END_HND            ,  
        
        ENC_PHYRETRAIN                   ,
        ENC_PHYRETRAIN_RETRAIN_HND       ,
        ENC_PHYRETRAIN_START_REQ_HND     ,

        ENC_TRAINERROR                   ,
        ENC_TRAINERROR_WAIT              ,

        ENC_MBTRAIN_VALTRAINCENTER       ,
        ENC_VALTRAINCENTER_END_HND       ,

        ENC_MBTRAIN_DATATRAINVREF        ,
        ENC_DATATRAINVREF_END_HND        ,

        ENC_LINKINIT                     ,
        ENC_LINKINIT_LP_WAKE_REQ_HND     ,
        ENC_LINKINIT_STATE_REQ_HND       ,

        ENC_ACTIVE                       ,
        ENC_L1                           ,
        ENC_L1_STATE                     ,
        ENC_EXIT_HS_HND                  ,

        ENC_D2C_TX_INIT_HND              ,
        ENC_TX_EYE_LFSR_CLEAR            ,
        ENC_TX_EYE_PAT_GEN               ,
        ENC_D2C_TX_RESULT_HND            ,
        ENC_D2C_TX_END_INIT_HND          ,

        ENC_D2C_RX_INIT_HND              ,
        ENC_RX_EYE_LFSR_CLEAR            ,
        ENC_RX_EYE_PAT_GEN               ,
        ENC_D2C_RX_RESULT_HND            ,
        ENC_D2C_RX_SWEEP_RESULT_HND      ,
        ENC_D2C_RX_END_INIT_HND};
  }

  
  // ltsm_map_encodings_e ordered_map_code[] = {DEGRADE_TO_0_15_LANES,DEGRADE_TO_0_7_LANES,DEGRADE_TO_8_15_LANES,
  //                                            DEGRADE_TO_0_3_LANES,DEGRADE_TO_4_7_LANES,DEGRADE_NOT_POSSIBLE};
  // constraint map_encodings{i_lane_map_code == ordered_map_code[idx];}
  
  // rand logic apply_reversal;
  // rand logic apply_deg;
  
  // constraint reversal_c {
  //   apply_reversal dist {1:/50 , 0:/50};
  // }
  // constraint deg_c {
  //   apply_deg dist {1:/80 , 0:/20};
  // }

  // function void post_randomize();
  //   idx = (idx + 1) % ordered_map_code.size();   // advance, wrap around
  // endfunction

endclass