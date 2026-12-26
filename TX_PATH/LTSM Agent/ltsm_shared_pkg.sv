package ltsm_shared_pkg;

    typedef enum logic [8:0] { 
        // RESET
        ENC_RESET                        = 9'h000,
        // SBINIT
        ENC_SBINIT                       = 9'h008,
        ENC_SBINIT_OUT_OF_RESET          = 9'h009, 
        ENC_SBINIT_DONE_HND              = 9'h00A,  

        // MBINIT 
        ENC_MBINIT_PARAM                 = 9'h010,
        ENC_MBINIT_CAL                   = 9'h018,

        ENC_MBINIT_REPAIRCLK             = 9'h020,
        ENC_MBINIT_REPAIRCLK_PAT_GEN     = 9'h021,
        ENC_REPAIRCLK_RESULT_HND         = 9'h022,  
        ENC_REPAIRCLK_DONE_HND           = 9'h023, 

        ENC_MBINIT_REPAIRVAL             = 9'h028,
        ENC_MBINIT_REPAIRVAL_PAT_GEN     = 9'h029, 
        ENC_REPAIRVAL_RESULT_HND         = 9'h02A,  // Send Result REQ
        ENC_REPAIRVAL_DONE_HND           = 9'h02B,  // Send Done REQ

        ENC_MBINIT_REVERSAL              = 9'h030,
        ENC_REVERSAL_CLEAR_LOG_HND       = 9'h031,  // Send Clear Error REQ
        ENC_MBINIT_REVERSAL_PER_LANE     = 9'h032,
        ENC_REVERSAL_RESULT_HND          = 9'h033,  // Check majority success
        ENC_MBINIT_REVERSAL_APPLY        = 9'h034,
        ENC_REVERSAL_DONE_HND            = 9'h035,  // Send Done REQ

        ENC_MBINIT_REPAIRMB              = 9'h038,
        ENC_MBINIT_REPAIRMB_APPLY_DEGRADE= 9'h03A,
        ENC_REPAIRMB_DONE_HND            = 9'h03B,

        ENC_MBTRAIN_VALVREF              = 9'h080,
        ENC_VALVREF_END_HND              = 9'h082,

        ENC_MBTRAIN_DATAVREF             = 9'h088,
        ENC_DATAVREF_END_HND             = 9'h08A,
        
        ENC_MBTRAIN_DTC1                 = 9'h090,
        ENC_DTC1_END_HND                 = 9'h092,

        ENC_MBTRAIN_RXCLKCAL             = 9'h098,
        ENC_RXCLKCAL_CLK_SHIFT_OP        = 9'h099,  
        ENC_RXCLKCAL_END_HND             = 9'h09A,

        ENC_MBTRAIN_VALTRAINVREF         = 9'h0E8,
        ENC_VALTRAINVREF_END_HND         = 9'h0EA, 

        ENC_MBTRAIN_RXDESKEW             = 9'h0A8,
        ENC_RXDESKEW_EQ_PRESET_HND       = 9'h0A9,
        ENC_RXDESKEW_DESKEW_OP           = 9'h0AA,
        ENC_RXDESKEW_DATACENTER_HND      = 9'h0AB,
        ENC_RXDESKEW_END_HND             = 9'h0AC,
        ENC_RXDESKEW_TRAIN_ERROR_HND     = 9'h0AD,

        ENC_MBTRAIN_DTC2                 = 9'h0B0,
        ENC_DTC2_END_HND                 = 9'h0B2,

        ENC_MBTRAIN_LINKSPEED            = 9'h0B8,
        ENC_LINKSPEED_DONE_HND           = 9'h0BA,  // 9'h0BA  Success → LinkInit
        ENC_LINKSPEED_ERROR_REQ          = 9'h0BB,  // 9'h0BB  Fail → Eval Error
        ENC_LINKSPEED_PHY_RETRAIN_HND    = 9'h0BC,  // 9'h0BC  Critical Fail → Retrain
        ENC_LINKSPEED_EXIT_REPAIR_HND    = 9'h0BD,  // 9'h0BD  Exit to Repair
        ENC_LINKSPEED_EXIT_SPEED_DEGRADE = 9'h0BE,  // 9'h0BE  Exit to SpeedDegrade

        ENC_MBTRAIN_REPAIR               = 9'h0C0,
        ENC_MBTRAIN_REPAIR_APPLY_DEGRADE = 9'h0C1,
        ENC_REPAIR_END_HND               = 9'h0C2,  // 9'h0C2  Send End REQ

        ENC_MBTRAIN_SPEEDIDLE            = 9'h0C8,
        ENC_SPEEDIDLE_END_HND            = 9'h0CA,

        ENC_MBTRAIN_TXSELFCAL            = 9'h0D0,
        ENC_TXSELFCAL_END_HND            = 9'h0D1,  
        
        ENC_PHYRETRAIN                   = 9'h0D8,
        ENC_PHYRETRAIN_RETRAIN_HND       = 9'h0D9,  // 9'h0D9  Sync with partner
        ENC_PHYRETRAIN_START_REQ_HND     = 9'h0DA,  // 9'h0DA  Choose next state

        ENC_TRAINERROR                   = 9'h040,
        ENC_TRAINERROR_WAIT              = 9'H041,

        ENC_MBTRAIN_VALTRAINCENTER       = 9'h0A0,
        ENC_VALTRAINCENTER_END_HND       = 9'h0A2,

        ENC_MBTRAIN_DATATRAINVREF        = 9'h0F0,
        ENC_DATATRAINVREF_END_HND        = 9'h0F2,

        ENC_LINKINIT                     = 9'h100,
        ENC_LINKINIT_LP_WAKE_REQ_HND     = 9'h101,  // 9'h101  Wake adapter
        ENC_LINKINIT_STATE_REQ_HND       = 9'h102,  // 9'h102  RDI state exchange

        ENC_ACTIVE                       = 9'h108, 
        ENC_L1                           = 9'h110,
        ENC_L1_STATE                     = 9'h111,  // 9'h111  Low power state
        ENC_EXIT_HS_HND                  = 9'h11A,  // 9'h11A  Wakeup from L1

        ENC_D2C_TX_INIT_HND              = 9'h180,  // 9'h180  Init handshake
        ENC_TX_EYE_LFSR_CLEAR            = 9'h181,
        ENC_TX_EYE_PAT_GEN               = 9'h182,
        ENC_D2C_TX_RESULT_HND            = 9'h183,  // 9'h183  Result handshake
        ENC_D2C_TX_END_INIT_HND          = 9'h184,  // 9'h184  End init handshake

        ENC_D2C_RX_INIT_HND              = 9'h188,  // 9'h188  Init handshake
        ENC_RX_EYE_LFSR_CLEAR            = 9'h189,
        ENC_RX_EYE_PAT_GEN               = 9'h18A,
        ENC_D2C_RX_RESULT_HND            = 9'h18B,  // 9'h18B  Result handshake
        ENC_D2C_RX_SWEEP_RESULT_HND      = 9'h18C,  // 9'h18C  Sweep result handshake
        ENC_D2C_RX_END_INIT_HND          = 9'h18D   // 9'h18D  End init handshake
    } ltsm_encodings_e;

    typedef enum logic [2:0] { 
        DEGRADE_NOT_POSSIBLE  = 3'b000,
        DEGRADE_TO_0_7_LANES  = 3'b001,
        DEGRADE_TO_8_15_LANES = 3'b010,
        DEGRADE_TO_0_3_LANES  = 3'b100,
        DEGRADE_TO_4_7_LANES  = 3'b101,
        DEGRADE_TO_0_15_LANES = 3'b011
    } ltsm_map_encodings_e;

    typedef enum logic { 
        DIFFERENTAIL_CLOCK = 1'b1,
        QUADRATURE_CLOCK   = 1'b0
    } half_rate_enable_e;

    typedef enum logic [2:0] {
        SCEN_1 = 3'b001,
        SCEN_2 = 3'b010,
        SCEN_3 = 3'b011,
        SCEN_4 = 3'b100,
        SCEN_5 = 3'b101,
        SCEN_6 = 3'b110,
        SCEN_7 = 3'b111
    } diff_scenarios;

endpackage 