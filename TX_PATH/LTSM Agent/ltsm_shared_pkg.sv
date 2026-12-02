package ltsm_shared_pkg;

    typedef enum logic [8:0] { 
        ENC_RESET                    = 9'h000,
        ENC_SBINIT                   = 9'h008,
        ENC_MBINIT_PARAM             = 9'h010,
        ENC_MBINIT_CAL               = 9'h018,
        ENC_MBINIT_REPAIRCLK         = 9'h020,
        ENC_MBINIT_REPAIRCLK_PAT_GEN = 9'h021,
        ENC_MBINIT_REPAIRVAL         = 9'h028,
        ENC_MBINIT_REPAIRVAL_PAT_GEN = 9'h029,   
        ENC_MBINIT_REVERSAL          = 9'h030,
        ENC_MBINIT_REVERSAL_PER_LANE = 9'h032,
        ENC_MBINIT_REVERSAL_APPLY    = 9'h034,
        ENC_MBINIT_REPAIRMB          = 9'h038,
        ENC_MBINIT_REPAIRMB_APPLY_DEGRADE = 9'h03A,
        ENC_MBTRAIN_VALVREF          = 9'h080,
        ENC_MBTRAIN_DATAVREF         = 9'h088,
        ENC_MBTRAIN_DTC1             = 9'h090, 
        ENC_MBTRAIN_RXCLKCAL         = 9'h098,
        ENC_MBTRAIN_VALTRAINVREF     = 9'h0E8,
        ENC_MBTRAIN_RXDESKEW         = 9'h0A8,
        ENC_MBTRAIN_DTC2             = 9'h0B0,
        ENC_MBTRAIN_LINKSPEED        = 9'h0B8,
        ENC_MBTRAIN_REPAIR           = 9'h0C0,
        ENC_MBTRAIN_REPAIR_APPLY_DEGRADE = 9'h0C1,
        ENC_MBTRAIN_SPEEDIDLE        = 9'h0C8,
        ENC_MBTRAIN_TXSELFCAL        = 9'h0D0,
        ENC_PHYRETRAIN               = 9'h0D8,
        ENC_TRAINERROR               = 9'h040,
        ENC_MBTRAIN_VALTRAINCENTER   = 9'h0A0,
        ENC_MBTRAIN_DATATRAINVREF    = 9'h0F0,
        ENC_LINKINIT                 = 9'h100,
        ENC_ACTIVE                   = 9'h108,
        ENC_L1                       = 9'h110,
        ENC_TX_EYE_LFSR_CLEAR        = 9'h181,
        ENC_TX_EYE_PAT_GEN           = 9'h182,
        ENC_RX_EYE_LFSR_CLEAR        = 9'h189,
        ENC_RX_EYE_PAT_GEN           = 9'h18A
    } ltsm_encodings_e;

    typedef enum logic [2:0] { 
        DEGRADE_NOT_POSSIBLE  = 3'b000;
        DEGRADE_TO_0_7_LANES  = 3'b001;
        DEGRADE_TO_8_15_LANES = 3'b010;
        DEGRADE_TO_0_3_LANES  = 3'b100;
        DEGRADE_TO_4_7_LANES  = 3'b101;
        DEGRADE_TO_0_15_LANES = 3'b011;
    } ltsm_map_encodings_e;

    typedef enum logic { 
        DIFFERENTAIL_CLOCK = 1'b1;
        QUADRATURE_CLOCK   = 1'b0;
    } half_rate_enable_e;


    `include "ltsm_seq_item.svh"
    `include "ltsm_sequence.svh"
    `include "ltsm_driver.svh"
    `include "ltsm_monitor.svh"
    `include "ltsm_sequencer.svh"
    `include "ltsm_agent.svh"
endpackage 