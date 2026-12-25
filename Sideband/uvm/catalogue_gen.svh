// GENERATED from Sideband_Message_Catalogue.csv by gen_catalogue.py. DO NOT EDIT BY HAND.
// Edit the CSV, rerun the script, commit both. Included inside tb_pkg, before phylink_seq_item.svh.
localparam int unsigned CAT_N        = 112;
localparam int unsigned CAT_N_DATA   = 8;
localparam int unsigned CAT_N_NODATA = 104;
localparam int unsigned CAT_UNIMPL_N = 83;

// Key = {msgcode[7:0], subcode[7:0], opcode[4:0]}. Index i is the same in every CAT_* array below.
localparam bit [20:0] CAT_KEY [CAT_N] = '{
  21'h002032, //   0 LinkMgmt.RDI.Req.Active
  21'h10219B, //   1 Rx Init D to C sweep done with results
  21'h10A052, //   2 LFSR_clear_error req
  21'h10A072, //   3 Tx Init D to C results req
  21'h10A0BB, //   4 Start Tx Init D to C eye sweep req
  21'h10A0D2, //   5 End Tx Init D to C eye sweep req
  21'h10A172, //   6 Rx Init D to C results req
  21'h114152, //   7 Start Rx Init D to C eye sweep resp
  21'h1141B2, //   8 End Rx Init D to C eye sweep resp
  21'h122012, //   9 SBINIT out of Reset
  21'h12A032, //  10 SBINIT done req
  21'h14A01B, //  11 MBINIT.PARAM configuration req
  21'h14A052, //  12 MBINIT.CAL Done req
  21'h14A072, //  13 MBINIT.REPAIRCLK init req
  21'h14A092, //  14 MBINIT.REPAIRCLK result req
  21'h14A112, //  15 MBINIT.REPAIRCLK done req
  21'h14A132, //  16 MBINIT.REPAIRVAL init req
  21'h14A152, //  17 MBINIT.REPAIRVAL result req
  21'h14A192, //  18 MBINIT.REPAIRVAL done req
  21'h14A1B2, //  19 MBINIT.REVERSALMB init req
  21'h14A1D2, //  20 MBINIT.REVERSALMB clear error req
  21'h14A1F2, //  21 MBINIT.REVERSALMB result req
  21'h14A212, //  22 MBINIT.REVERSALMB done req
  21'h14A232, //  23 MBINIT.REPAIRMB start req
  21'h14A272, //  24 MBINIT.REPAIRMB end req
  21'h14A292, //  25 MBINIT.REPAIRMB apply degrade req
  21'h16A012, //  26 MBTRAIN.VALVREF start req
  21'h16A032, //  27 MBTRAIN.VALVREF end req
  21'h16A052, //  28 MBTRAIN.DATAVREF start req
  21'h16A072, //  29 MBTRAIN.DATAVREF end req
  21'h16A092, //  30 MBTRAIN.SPEEDIDLE done req
  21'h16A0B2, //  31 MBTRAIN.TXSELFCAL Done req
  21'h16A0D2, //  32 MBTRAIN.RXCLKCAL start req
  21'h16A0F2, //  33 MBTRAIN.RXCLKCAL done req
  21'h16A112, //  34 MBTRAIN.VALTRAINCENTER start req
  21'h16A132, //  35 MBTRAIN.VALTRAINCENTER done req
  21'h16A152, //  36 MBTRAIN.VALTRAINVREF start req
  21'h16A172, //  37 MBTRAIN.VALTRAINVREF done req
  21'h16A192, //  38 MBTRAIN.DATATRAINCENTER1 start req
  21'h16A1B2, //  39 MBTRAIN.DATATRAINCENTER1 end req
  21'h16A1D2, //  40 MBTRAIN.DATATRAINVREF start req
  21'h16A212, //  41 MBTRAIN.DATATRAINVREF end req
  21'h16A232, //  42 MBTRAIN.RXDESKEW start req
  21'h16A252, //  43 MBTRAIN.RXDESKEW end req
  21'h16A272, //  44 MBTRAIN.DATATRAINCENTER2 start req
  21'h16A292, //  45 MBTRAIN.DATATRAINCENTER2 end req
  21'h16A2B2, //  46 MBTRAIN.LINKSPEED start req
  21'h16A2D2, //  47 MBTRAIN.LINKSPEED error req
  21'h16A2F2, //  48 MBTRAIN.LINKSPEED exit to repair req
  21'h16A312, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  21'h16A332, //  50 MBTRAIN.LINKSPEED done req
  21'h16A372, //  51 MBTRAIN.REPAIR init req
  21'h16A3B2, //  52 MBTRAIN.REPAIR end req
  21'h16A3D2, //  53 MBTRAIN.REPAIR Apply degrade req
  21'h16A3F2, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  21'h18A032, //  55 PHYRETRAIN.retrain start req
  21'h1CA012, //  56 TRAINERROR Entry req
  21'h004032, //  57 LinkMgmt.RDI.Rsp.Active
  21'h10A15B, //  58 Start Rx Init D to C eye sweep req
  21'h10A1B2, //  59 End Rx Init D to C eye sweep req
  21'h114052, //  60 LFSR_clear_error resp
  21'h11407B, //  61 Tx Init D to C results resp
  21'h1140B2, //  62 Start Tx Init D to C eye sweep resp
  21'h1140D2, //  63 End Tx Init D to C eye sweep resp
  21'h11417B, //  64 Rx Init D to C results resp
  21'h134032, //  65 SBINIT done resp
  21'h15401B, //  66 MBINIT.PARAM configuration resp
  21'h154052, //  67 MBINIT.CAL Done resp
  21'h154072, //  68 MBINIT.REPAIRCLK init resp
  21'h154092, //  69 MBINIT.REPAIRCLK result resp
  21'h154112, //  70 MBINIT.REPAIRCLK done resp
  21'h154132, //  71 MBINIT.REPAIRVAL init resp
  21'h154152, //  72 MBINIT.REPAIRVAL result resp
  21'h154192, //  73 MBINIT.REPAIRVAL done resp
  21'h1541B2, //  74 MBINIT.REVERSALMB init resp
  21'h1541D2, //  75 MBINIT.REVERSALMB clear error resp
  21'h1541FB, //  76 MBINIT.REVERSALMB result resp
  21'h154212, //  77 MBINIT.REVERSALMB done resp
  21'h154232, //  78 MBINIT.REPAIRMB start resp
  21'h154272, //  79 MBINIT.REPAIRMB end resp
  21'h154292, //  80 MBINIT.REPAIRMB apply degrade resp
  21'h174012, //  81 MBTRAIN.VALVREF start resp
  21'h174032, //  82 MBTRAIN.VALVREF end resp
  21'h174052, //  83 MBTRAIN.DATAVREF start resp
  21'h174072, //  84 MBTRAIN.DATAVREF end resp
  21'h174092, //  85 MBTRAIN.SPEEDIDLE done resp
  21'h1740B2, //  86 MBTRAIN.TXSELFCAL Done resp
  21'h1740D2, //  87 MBTRAIN.RXCLKCAL start resp
  21'h1740F2, //  88 MBTRAIN.RXCLKCAL done resp
  21'h174112, //  89 MBTRAIN.VALTRAINCENTER start resp
  21'h174132, //  90 MBTRAIN.VALTRAINCENTER done resp
  21'h174152, //  91 MBTRAIN.VALTRAINVREF start resp
  21'h174172, //  92 MBTRAIN.VALTRAINVREF done resp
  21'h174192, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  21'h1741B2, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  21'h1741D2, //  95 MBTRAIN.DATATRAINVREF start resp
  21'h174212, //  96 MBTRAIN.DATATRAINVREF end resp
  21'h174232, //  97 MBTRAIN.RXDESKEW start resp
  21'h174252, //  98 MBTRAIN.RXDESKEW end resp
  21'h174272, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  21'h174292, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  21'h1742B2, // 101 MBTRAIN.LINKSPEED start resp
  21'h1742D2, // 102 MBTRAIN.LINKSPEED error resp
  21'h1742F2, // 103 MBTRAIN.LINKSPEED exit to repair resp
  21'h174312, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  21'h174332, // 105 MBTRAIN.LINKSPEED done resp
  21'h174372, // 106 MBTRAIN.REPAIR init resp
  21'h1743B2, // 107 MBTRAIN.REPAIR end resp
  21'h1743D2, // 108 MBTRAIN.REPAIR Apply degrade resp
  21'h1743F2, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  21'h194032, // 110 PHYRETRAIN.retrain start resp
  21'h1D4012 // 111 TRAINERROR Entry resp
};

// 9-bit RTL decoding value (o_tx_decoding / o_rx_decoding).
localparam bit [8:0] CAT_DEC [CAT_N] = '{
  9'h102, //   0 LinkMgmt.RDI.Req.Active
  9'h18C, //   1 Rx Init D to C sweep done with results
  9'h181, //   2 LFSR_clear_error req
  9'h183, //   3 Tx Init D to C results req
  9'h180, //   4 Start Tx Init D to C eye sweep req
  9'h184, //   5 End Tx Init D to C eye sweep req
  9'h18B, //   6 Rx Init D to C results req
  9'h188, //   7 Start Rx Init D to C eye sweep resp
  9'h18D, //   8 End Rx Init D to C eye sweep resp
  9'h008, //   9 SBINIT out of Reset
  9'h009, //  10 SBINIT done req
  9'h010, //  11 MBINIT.PARAM configuration req
  9'h018, //  12 MBINIT.CAL Done req
  9'h020, //  13 MBINIT.REPAIRCLK init req
  9'h023, //  14 MBINIT.REPAIRCLK result req
  9'h024, //  15 MBINIT.REPAIRCLK done req
  9'h028, //  16 MBINIT.REPAIRVAL init req
  9'h02B, //  17 MBINIT.REPAIRVAL result req
  9'h02C, //  18 MBINIT.REPAIRVAL done req
  9'h030, //  19 MBINIT.REVERSALMB init req
  9'h031, //  20 MBINIT.REVERSALMB clear error req
  9'h033, //  21 MBINIT.REVERSALMB result req
  9'h034, //  22 MBINIT.REVERSALMB done req
  9'h038, //  23 MBINIT.REPAIRMB start req
  9'h03D, //  24 MBINIT.REPAIRMB end req
  9'h03C, //  25 MBINIT.REPAIRMB apply degrade req
  9'h080, //  26 MBTRAIN.VALVREF start req
  9'h082, //  27 MBTRAIN.VALVREF end req
  9'h088, //  28 MBTRAIN.DATAVREF start req
  9'h08A, //  29 MBTRAIN.DATAVREF end req
  9'h0CA, //  30 MBTRAIN.SPEEDIDLE done req
  9'h0D0, //  31 MBTRAIN.TXSELFCAL Done req
  9'h098, //  32 MBTRAIN.RXCLKCAL start req
  9'h09A, //  33 MBTRAIN.RXCLKCAL done req
  9'h0A0, //  34 MBTRAIN.VALTRAINCENTER start req
  9'h0A2, //  35 MBTRAIN.VALTRAINCENTER done req
  9'h0E8, //  36 MBTRAIN.VALTRAINVREF start req
  9'h0EA, //  37 MBTRAIN.VALTRAINVREF done req
  9'h090, //  38 MBTRAIN.DATATRAINCENTER1 start req
  9'h092, //  39 MBTRAIN.DATATRAINCENTER1 end req
  9'h0F0, //  40 MBTRAIN.DATATRAINVREF start req
  9'h0F2, //  41 MBTRAIN.DATATRAINVREF end req
  9'h0A8, //  42 MBTRAIN.RXDESKEW start req
  9'h0AC, //  43 MBTRAIN.RXDESKEW end req
  9'h0B0, //  44 MBTRAIN.DATATRAINCENTER2 start req
  9'h0B2, //  45 MBTRAIN.DATATRAINCENTER2 end req
  9'h0B8, //  46 MBTRAIN.LINKSPEED start req
  9'h0BB, //  47 MBTRAIN.LINKSPEED error req
  9'h0BD, //  48 MBTRAIN.LINKSPEED exit to repair req
  9'h0BE, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  9'h0BA, //  50 MBTRAIN.LINKSPEED done req
  9'h0C0, //  51 MBTRAIN.REPAIR init req
  9'h0C2, //  52 MBTRAIN.REPAIR end req
  9'h0C1, //  53 MBTRAIN.REPAIR Apply degrade req
  9'h0BC, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  9'h0DA, //  55 PHYRETRAIN.retrain start req
  9'h040, //  56 TRAINERROR Entry req
  9'h102, //  57 LinkMgmt.RDI.Rsp.Active
  9'h188, //  58 Start Rx Init D to C eye sweep req
  9'h18D, //  59 End Rx Init D to C eye sweep req
  9'h181, //  60 LFSR_clear_error resp
  9'h183, //  61 Tx Init D to C results resp
  9'h180, //  62 Start Tx Init D to C eye sweep resp
  9'h184, //  63 End Tx Init D to C eye sweep resp
  9'h18B, //  64 Rx Init D to C results resp
  9'h00A, //  65 SBINIT done resp
  9'h010, //  66 MBINIT.PARAM configuration resp
  9'h018, //  67 MBINIT.CAL Done resp
  9'h020, //  68 MBINIT.REPAIRCLK init resp
  9'h022, //  69 MBINIT.REPAIRCLK result resp
  9'h023, //  70 MBINIT.REPAIRCLK done resp
  9'h028, //  71 MBINIT.REPAIRVAL init resp
  9'h02A, //  72 MBINIT.REPAIRVAL result resp
  9'h02B, //  73 MBINIT.REPAIRVAL done resp
  9'h030, //  74 MBINIT.REVERSALMB init resp
  9'h031, //  75 MBINIT.REVERSALMB clear error resp
  9'h033, //  76 MBINIT.REVERSALMB result resp
  9'h035, //  77 MBINIT.REVERSALMB done resp
  9'h038, //  78 MBINIT.REPAIRMB start resp
  9'h03B, //  79 MBINIT.REPAIRMB end resp
  9'h03A, //  80 MBINIT.REPAIRMB apply degrade resp
  9'h080, //  81 MBTRAIN.VALVREF start resp
  9'h082, //  82 MBTRAIN.VALVREF end resp
  9'h088, //  83 MBTRAIN.DATAVREF start resp
  9'h08A, //  84 MBTRAIN.DATAVREF end resp
  9'h0CA, //  85 MBTRAIN.SPEEDIDLE done resp
  9'h0D1, //  86 MBTRAIN.TXSELFCAL Done resp
  9'h098, //  87 MBTRAIN.RXCLKCAL start resp
  9'h09A, //  88 MBTRAIN.RXCLKCAL done resp
  9'h0A0, //  89 MBTRAIN.VALTRAINCENTER start resp
  9'h0A2, //  90 MBTRAIN.VALTRAINCENTER done resp
  9'h0E8, //  91 MBTRAIN.VALTRAINVREF start resp
  9'h0EA, //  92 MBTRAIN.VALTRAINVREF done resp
  9'h090, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  9'h092, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  9'h0F0, //  95 MBTRAIN.DATATRAINVREF start resp
  9'h0F2, //  96 MBTRAIN.DATATRAINVREF end resp
  9'h0A8, //  97 MBTRAIN.RXDESKEW start resp
  9'h0AC, //  98 MBTRAIN.RXDESKEW end resp
  9'h0B0, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  9'h0B2, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  9'h0B8, // 101 MBTRAIN.LINKSPEED start resp
  9'h0BF, // 102 MBTRAIN.LINKSPEED error resp
  9'h0BD, // 103 MBTRAIN.LINKSPEED exit to repair resp
  9'h0BE, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  9'h0BA, // 105 MBTRAIN.LINKSPEED done resp
  9'h0C0, // 106 MBTRAIN.REPAIR init resp
  9'h0C2, // 107 MBTRAIN.REPAIR end resp
  9'h0C1, // 108 MBTRAIN.REPAIR Apply degrade resp
  9'h0BC, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  9'h0DA, // 110 PHYRETRAIN.retrain start resp
  9'h040 // 111 TRAINERROR Entry resp
};

// 9-bit RTL encoding value (i_tx_encoding when CAT_DEST_TX == 0, i_rx_encoding when CAT_DEST_TX == 1).
// Index i matches CAT_KEY[i], CAT_DEC[i], CAT_DEST_TX[i].
localparam bit [8:0] CAT_ENC [CAT_N] = '{
  9'h102, //   0 LinkMgmt.RDI.Req.Active
  9'h18C, //   1 Rx Init D to C sweep done with results
  9'h181, //   2 LFSR_clear_error req
  9'h183, //   3 Tx Init D to C results req
  9'h180, //   4 Start Tx Init D to C eye sweep req
  9'h184, //   5 End Tx Init D to C eye sweep req
  9'h18B, //   6 Rx Init D to C results req
  9'h188, //   7 Start Rx Init D to C eye sweep resp
  9'h18D, //   8 End Rx Init D to C eye sweep resp
  9'h009, //   9 SBINIT out of Reset
  9'h00A, //  10 SBINIT done req
  9'h010, //  11 MBINIT.PARAM configuration req
  9'h018, //  12 MBINIT.CAL Done req
  9'h020, //  13 MBINIT.REPAIRCLK init req
  9'h022, //  14 MBINIT.REPAIRCLK result req
  9'h023, //  15 MBINIT.REPAIRCLK done req
  9'h028, //  16 MBINIT.REPAIRVAL init req
  9'h02A, //  17 MBINIT.REPAIRVAL result req
  9'h02B, //  18 MBINIT.REPAIRVAL done req
  9'h030, //  19 MBINIT.REVERSALMB init req
  9'h031, //  20 MBINIT.REVERSALMB clear error req
  9'h033, //  21 MBINIT.REVERSALMB result req
  9'h035, //  22 MBINIT.REVERSALMB done req
  9'h038, //  23 MBINIT.REPAIRMB start req
  9'h03B, //  24 MBINIT.REPAIRMB end req
  9'h03A, //  25 MBINIT.REPAIRMB apply degrade req
  9'h080, //  26 MBTRAIN.VALVREF start req
  9'h082, //  27 MBTRAIN.VALVREF end req
  9'h088, //  28 MBTRAIN.DATAVREF start req
  9'h08A, //  29 MBTRAIN.DATAVREF end req
  9'h0CA, //  30 MBTRAIN.SPEEDIDLE done req
  9'h0D1, //  31 MBTRAIN.TXSELFCAL Done req
  9'h098, //  32 MBTRAIN.RXCLKCAL start req
  9'h09A, //  33 MBTRAIN.RXCLKCAL done req
  9'h0A0, //  34 MBTRAIN.VALTRAINCENTER start req
  9'h0A2, //  35 MBTRAIN.VALTRAINCENTER done req
  9'h0E8, //  36 MBTRAIN.VALTRAINVREF start req
  9'h0EA, //  37 MBTRAIN.VALTRAINVREF done req
  9'h090, //  38 MBTRAIN.DATATRAINCENTER1 start req
  9'h092, //  39 MBTRAIN.DATATRAINCENTER1 end req
  9'h0F0, //  40 MBTRAIN.DATATRAINVREF start req
  9'h0F2, //  41 MBTRAIN.DATATRAINVREF end req
  9'h0A8, //  42 MBTRAIN.RXDESKEW start req
  9'h0AC, //  43 MBTRAIN.RXDESKEW end req
  9'h0B0, //  44 MBTRAIN.DATATRAINCENTER2 start req
  9'h0B2, //  45 MBTRAIN.DATATRAINCENTER2 end req
  9'h0B8, //  46 MBTRAIN.LINKSPEED start req
  9'h0BB, //  47 MBTRAIN.LINKSPEED error req
  9'h0BD, //  48 MBTRAIN.LINKSPEED exit to repair req
  9'h0BE, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  9'h0BA, //  50 MBTRAIN.LINKSPEED done req
  9'h0C0, //  51 MBTRAIN.REPAIR init req
  9'h0C2, //  52 MBTRAIN.REPAIR end req
  9'h0C1, //  53 MBTRAIN.REPAIR Apply degrade req
  9'h0BC, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  9'h0DA, //  55 PHYRETRAIN.retrain start req
  9'h040, //  56 TRAINERROR Entry req
  9'h102, //  57 LinkMgmt.RDI.Rsp.Active
  9'h188, //  58 Start Rx Init D to C eye sweep req
  9'h18D, //  59 End Rx Init D to C eye sweep req
  9'h181, //  60 LFSR_clear_error resp
  9'h183, //  61 Tx Init D to C results resp
  9'h180, //  62 Start Tx Init D to C eye sweep resp
  9'h184, //  63 End Tx Init D to C eye sweep resp
  9'h18B, //  64 Rx Init D to C results resp
  9'h009, //  65 SBINIT done resp
  9'h012, //  66 MBINIT.PARAM configuration resp
  9'h018, //  67 MBINIT.CAL Done resp
  9'h020, //  68 MBINIT.REPAIRCLK init resp
  9'h023, //  69 MBINIT.REPAIRCLK result resp
  9'h024, //  70 MBINIT.REPAIRCLK done resp
  9'h028, //  71 MBINIT.REPAIRVAL init resp
  9'h02B, //  72 MBINIT.REPAIRVAL result resp
  9'h02C, //  73 MBINIT.REPAIRVAL done resp
  9'h030, //  74 MBINIT.REVERSALMB init resp
  9'h031, //  75 MBINIT.REVERSALMB clear error resp
  9'h033, //  76 MBINIT.REVERSALMB result resp
  9'h034, //  77 MBINIT.REVERSALMB done resp
  9'h038, //  78 MBINIT.REPAIRMB start resp
  9'h03D, //  79 MBINIT.REPAIRMB end resp
  9'h03C, //  80 MBINIT.REPAIRMB apply degrade resp
  9'h080, //  81 MBTRAIN.VALVREF start resp
  9'h082, //  82 MBTRAIN.VALVREF end resp
  9'h088, //  83 MBTRAIN.DATAVREF start resp
  9'h08A, //  84 MBTRAIN.DATAVREF end resp
  9'h0CA, //  85 MBTRAIN.SPEEDIDLE done resp
  9'h0D0, //  86 MBTRAIN.TXSELFCAL Done resp
  9'h098, //  87 MBTRAIN.RXCLKCAL start resp
  9'h09A, //  88 MBTRAIN.RXCLKCAL done resp
  9'h0A0, //  89 MBTRAIN.VALTRAINCENTER start resp
  9'h0A2, //  90 MBTRAIN.VALTRAINCENTER done resp
  9'h0E8, //  91 MBTRAIN.VALTRAINVREF start resp
  9'h0EA, //  92 MBTRAIN.VALTRAINVREF done resp
  9'h090, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  9'h092, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  9'h0F0, //  95 MBTRAIN.DATATRAINVREF start resp
  9'h0F2, //  96 MBTRAIN.DATATRAINVREF end resp
  9'h0A8, //  97 MBTRAIN.RXDESKEW start resp
  9'h0AC, //  98 MBTRAIN.RXDESKEW end resp
  9'h0B0, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  9'h0B2, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  9'h0B8, // 101 MBTRAIN.LINKSPEED start resp
  9'h0BF, // 102 MBTRAIN.LINKSPEED error resp
  9'h0BD, // 103 MBTRAIN.LINKSPEED exit to repair resp
  9'h0BE, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  9'h0BA, // 105 MBTRAIN.LINKSPEED done resp
  9'h0C0, // 106 MBTRAIN.REPAIR init resp
  9'h0C2, // 107 MBTRAIN.REPAIR end resp
  9'h0C1, // 108 MBTRAIN.REPAIR Apply degrade resp
  9'h0BC, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  9'h0DA, // 110 PHYRETRAIN.retrain start resp
  9'h040 // 111 TRAINERROR Entry resp
};

// Message type: 1 = REQ, 0 = RESP.
localparam bit CAT_IS_REQ [CAT_N] = '{
  1'b1, //   0 LinkMgmt.RDI.Req.Active
  1'b1, //   1 Rx Init D to C sweep done with results
  1'b1, //   2 LFSR_clear_error req
  1'b1, //   3 Tx Init D to C results req
  1'b1, //   4 Start Tx Init D to C eye sweep req
  1'b1, //   5 End Tx Init D to C eye sweep req
  1'b1, //   6 Rx Init D to C results req
  1'b0, //   7 Start Rx Init D to C eye sweep resp
  1'b0, //   8 End Rx Init D to C eye sweep resp
  1'b1, //   9 SBINIT out of Reset
  1'b1, //  10 SBINIT done req
  1'b1, //  11 MBINIT.PARAM configuration req
  1'b1, //  12 MBINIT.CAL Done req
  1'b1, //  13 MBINIT.REPAIRCLK init req
  1'b1, //  14 MBINIT.REPAIRCLK result req
  1'b1, //  15 MBINIT.REPAIRCLK done req
  1'b1, //  16 MBINIT.REPAIRVAL init req
  1'b1, //  17 MBINIT.REPAIRVAL result req
  1'b1, //  18 MBINIT.REPAIRVAL done req
  1'b1, //  19 MBINIT.REVERSALMB init req
  1'b1, //  20 MBINIT.REVERSALMB clear error req
  1'b1, //  21 MBINIT.REVERSALMB result req
  1'b1, //  22 MBINIT.REVERSALMB done req
  1'b1, //  23 MBINIT.REPAIRMB start req
  1'b1, //  24 MBINIT.REPAIRMB end req
  1'b1, //  25 MBINIT.REPAIRMB apply degrade req
  1'b1, //  26 MBTRAIN.VALVREF start req
  1'b1, //  27 MBTRAIN.VALVREF end req
  1'b1, //  28 MBTRAIN.DATAVREF start req
  1'b1, //  29 MBTRAIN.DATAVREF end req
  1'b1, //  30 MBTRAIN.SPEEDIDLE done req
  1'b1, //  31 MBTRAIN.TXSELFCAL Done req
  1'b1, //  32 MBTRAIN.RXCLKCAL start req
  1'b1, //  33 MBTRAIN.RXCLKCAL done req
  1'b1, //  34 MBTRAIN.VALTRAINCENTER start req
  1'b1, //  35 MBTRAIN.VALTRAINCENTER done req
  1'b1, //  36 MBTRAIN.VALTRAINVREF start req
  1'b1, //  37 MBTRAIN.VALTRAINVREF done req
  1'b1, //  38 MBTRAIN.DATATRAINCENTER1 start req
  1'b1, //  39 MBTRAIN.DATATRAINCENTER1 end req
  1'b1, //  40 MBTRAIN.DATATRAINVREF start req
  1'b1, //  41 MBTRAIN.DATATRAINVREF end req
  1'b1, //  42 MBTRAIN.RXDESKEW start req
  1'b1, //  43 MBTRAIN.RXDESKEW end req
  1'b1, //  44 MBTRAIN.DATATRAINCENTER2 start req
  1'b1, //  45 MBTRAIN.DATATRAINCENTER2 end req
  1'b1, //  46 MBTRAIN.LINKSPEED start req
  1'b1, //  47 MBTRAIN.LINKSPEED error req
  1'b1, //  48 MBTRAIN.LINKSPEED exit to repair req
  1'b1, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  1'b1, //  50 MBTRAIN.LINKSPEED done req
  1'b1, //  51 MBTRAIN.REPAIR init req
  1'b1, //  52 MBTRAIN.REPAIR end req
  1'b1, //  53 MBTRAIN.REPAIR Apply degrade req
  1'b1, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  1'b1, //  55 PHYRETRAIN.retrain start req
  1'b1, //  56 TRAINERROR Entry req
  1'b0, //  57 LinkMgmt.RDI.Rsp.Active
  1'b1, //  58 Start Rx Init D to C eye sweep req
  1'b1, //  59 End Rx Init D to C eye sweep req
  1'b0, //  60 LFSR_clear_error resp
  1'b0, //  61 Tx Init D to C results resp
  1'b0, //  62 Start Tx Init D to C eye sweep resp
  1'b0, //  63 End Tx Init D to C eye sweep resp
  1'b0, //  64 Rx Init D to C results resp
  1'b0, //  65 SBINIT done resp
  1'b0, //  66 MBINIT.PARAM configuration resp
  1'b0, //  67 MBINIT.CAL Done resp
  1'b0, //  68 MBINIT.REPAIRCLK init resp
  1'b0, //  69 MBINIT.REPAIRCLK result resp
  1'b0, //  70 MBINIT.REPAIRCLK done resp
  1'b0, //  71 MBINIT.REPAIRVAL init resp
  1'b0, //  72 MBINIT.REPAIRVAL result resp
  1'b0, //  73 MBINIT.REPAIRVAL done resp
  1'b0, //  74 MBINIT.REVERSALMB init resp
  1'b0, //  75 MBINIT.REVERSALMB clear error resp
  1'b0, //  76 MBINIT.REVERSALMB result resp
  1'b0, //  77 MBINIT.REVERSALMB done resp
  1'b0, //  78 MBINIT.REPAIRMB start resp
  1'b0, //  79 MBINIT.REPAIRMB end resp
  1'b0, //  80 MBINIT.REPAIRMB apply degrade resp
  1'b0, //  81 MBTRAIN.VALVREF start resp
  1'b0, //  82 MBTRAIN.VALVREF end resp
  1'b0, //  83 MBTRAIN.DATAVREF start resp
  1'b0, //  84 MBTRAIN.DATAVREF end resp
  1'b0, //  85 MBTRAIN.SPEEDIDLE done resp
  1'b0, //  86 MBTRAIN.TXSELFCAL Done resp
  1'b0, //  87 MBTRAIN.RXCLKCAL start resp
  1'b0, //  88 MBTRAIN.RXCLKCAL done resp
  1'b0, //  89 MBTRAIN.VALTRAINCENTER start resp
  1'b0, //  90 MBTRAIN.VALTRAINCENTER done resp
  1'b0, //  91 MBTRAIN.VALTRAINVREF start resp
  1'b0, //  92 MBTRAIN.VALTRAINVREF done resp
  1'b0, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  1'b0, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  1'b0, //  95 MBTRAIN.DATATRAINVREF start resp
  1'b0, //  96 MBTRAIN.DATATRAINVREF end resp
  1'b0, //  97 MBTRAIN.RXDESKEW start resp
  1'b0, //  98 MBTRAIN.RXDESKEW end resp
  1'b0, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  1'b0, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  1'b0, // 101 MBTRAIN.LINKSPEED start resp
  1'b0, // 102 MBTRAIN.LINKSPEED error resp
  1'b0, // 103 MBTRAIN.LINKSPEED exit to repair resp
  1'b0, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  1'b0, // 105 MBTRAIN.LINKSPEED done resp
  1'b0, // 106 MBTRAIN.REPAIR init resp
  1'b0, // 107 MBTRAIN.REPAIR end resp
  1'b0, // 108 MBTRAIN.REPAIR Apply degrade resp
  1'b0, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  1'b0, // 110 PHYRETRAIN.retrain start resp
  1'b0 // 111 TRAINERROR Entry resp
};

// Destination: 1 = TX, 0 = RX.
localparam bit CAT_DEST_TX [CAT_N] = '{
  1'b0, //   0 LinkMgmt.RDI.Req.Active
  1'b0, //   1 Rx Init D to C sweep done with results
  1'b0, //   2 LFSR_clear_error req
  1'b0, //   3 Tx Init D to C results req
  1'b0, //   4 Start Tx Init D to C eye sweep req
  1'b0, //   5 End Tx Init D to C eye sweep req
  1'b0, //   6 Rx Init D to C results req
  1'b0, //   7 Start Rx Init D to C eye sweep resp
  1'b0, //   8 End Rx Init D to C eye sweep resp
  1'b0, //   9 SBINIT out of Reset
  1'b0, //  10 SBINIT done req
  1'b0, //  11 MBINIT.PARAM configuration req
  1'b0, //  12 MBINIT.CAL Done req
  1'b0, //  13 MBINIT.REPAIRCLK init req
  1'b0, //  14 MBINIT.REPAIRCLK result req
  1'b0, //  15 MBINIT.REPAIRCLK done req
  1'b0, //  16 MBINIT.REPAIRVAL init req
  1'b0, //  17 MBINIT.REPAIRVAL result req
  1'b0, //  18 MBINIT.REPAIRVAL done req
  1'b0, //  19 MBINIT.REVERSALMB init req
  1'b0, //  20 MBINIT.REVERSALMB clear error req
  1'b0, //  21 MBINIT.REVERSALMB result req
  1'b0, //  22 MBINIT.REVERSALMB done req
  1'b0, //  23 MBINIT.REPAIRMB start req
  1'b0, //  24 MBINIT.REPAIRMB end req
  1'b0, //  25 MBINIT.REPAIRMB apply degrade req
  1'b0, //  26 MBTRAIN.VALVREF start req
  1'b0, //  27 MBTRAIN.VALVREF end req
  1'b0, //  28 MBTRAIN.DATAVREF start req
  1'b0, //  29 MBTRAIN.DATAVREF end req
  1'b0, //  30 MBTRAIN.SPEEDIDLE done req
  1'b0, //  31 MBTRAIN.TXSELFCAL Done req
  1'b0, //  32 MBTRAIN.RXCLKCAL start req
  1'b0, //  33 MBTRAIN.RXCLKCAL done req
  1'b0, //  34 MBTRAIN.VALTRAINCENTER start req
  1'b0, //  35 MBTRAIN.VALTRAINCENTER done req
  1'b0, //  36 MBTRAIN.VALTRAINVREF start req
  1'b0, //  37 MBTRAIN.VALTRAINVREF done req
  1'b0, //  38 MBTRAIN.DATATRAINCENTER1 start req
  1'b0, //  39 MBTRAIN.DATATRAINCENTER1 end req
  1'b0, //  40 MBTRAIN.DATATRAINVREF start req
  1'b0, //  41 MBTRAIN.DATATRAINVREF end req
  1'b0, //  42 MBTRAIN.RXDESKEW start req
  1'b0, //  43 MBTRAIN.RXDESKEW end req
  1'b0, //  44 MBTRAIN.DATATRAINCENTER2 start req
  1'b0, //  45 MBTRAIN.DATATRAINCENTER2 end req
  1'b0, //  46 MBTRAIN.LINKSPEED start req
  1'b0, //  47 MBTRAIN.LINKSPEED error req
  1'b0, //  48 MBTRAIN.LINKSPEED exit to repair req
  1'b0, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  1'b0, //  50 MBTRAIN.LINKSPEED done req
  1'b0, //  51 MBTRAIN.REPAIR init req
  1'b0, //  52 MBTRAIN.REPAIR end req
  1'b0, //  53 MBTRAIN.REPAIR Apply degrade req
  1'b0, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  1'b0, //  55 PHYRETRAIN.retrain start req
  1'b0, //  56 TRAINERROR Entry req
  1'b1, //  57 LinkMgmt.RDI.Rsp.Active
  1'b1, //  58 Start Rx Init D to C eye sweep req
  1'b1, //  59 End Rx Init D to C eye sweep req
  1'b1, //  60 LFSR_clear_error resp
  1'b1, //  61 Tx Init D to C results resp
  1'b1, //  62 Start Tx Init D to C eye sweep resp
  1'b1, //  63 End Tx Init D to C eye sweep resp
  1'b1, //  64 Rx Init D to C results resp
  1'b1, //  65 SBINIT done resp
  1'b1, //  66 MBINIT.PARAM configuration resp
  1'b1, //  67 MBINIT.CAL Done resp
  1'b1, //  68 MBINIT.REPAIRCLK init resp
  1'b1, //  69 MBINIT.REPAIRCLK result resp
  1'b1, //  70 MBINIT.REPAIRCLK done resp
  1'b1, //  71 MBINIT.REPAIRVAL init resp
  1'b1, //  72 MBINIT.REPAIRVAL result resp
  1'b1, //  73 MBINIT.REPAIRVAL done resp
  1'b1, //  74 MBINIT.REVERSALMB init resp
  1'b1, //  75 MBINIT.REVERSALMB clear error resp
  1'b1, //  76 MBINIT.REVERSALMB result resp
  1'b1, //  77 MBINIT.REVERSALMB done resp
  1'b1, //  78 MBINIT.REPAIRMB start resp
  1'b1, //  79 MBINIT.REPAIRMB end resp
  1'b1, //  80 MBINIT.REPAIRMB apply degrade resp
  1'b1, //  81 MBTRAIN.VALVREF start resp
  1'b1, //  82 MBTRAIN.VALVREF end resp
  1'b1, //  83 MBTRAIN.DATAVREF start resp
  1'b1, //  84 MBTRAIN.DATAVREF end resp
  1'b1, //  85 MBTRAIN.SPEEDIDLE done resp
  1'b1, //  86 MBTRAIN.TXSELFCAL Done resp
  1'b1, //  87 MBTRAIN.RXCLKCAL start resp
  1'b1, //  88 MBTRAIN.RXCLKCAL done resp
  1'b1, //  89 MBTRAIN.VALTRAINCENTER start resp
  1'b1, //  90 MBTRAIN.VALTRAINCENTER done resp
  1'b1, //  91 MBTRAIN.VALTRAINVREF start resp
  1'b1, //  92 MBTRAIN.VALTRAINVREF done resp
  1'b1, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  1'b1, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  1'b1, //  95 MBTRAIN.DATATRAINVREF start resp
  1'b1, //  96 MBTRAIN.DATATRAINVREF end resp
  1'b1, //  97 MBTRAIN.RXDESKEW start resp
  1'b1, //  98 MBTRAIN.RXDESKEW end resp
  1'b1, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  1'b1, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  1'b1, // 101 MBTRAIN.LINKSPEED start resp
  1'b1, // 102 MBTRAIN.LINKSPEED error resp
  1'b1, // 103 MBTRAIN.LINKSPEED exit to repair resp
  1'b1, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  1'b1, // 105 MBTRAIN.LINKSPEED done resp
  1'b1, // 106 MBTRAIN.REPAIR init resp
  1'b1, // 107 MBTRAIN.REPAIR end resp
  1'b1, // 108 MBTRAIN.REPAIR Apply degrade resp
  1'b1, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  1'b1, // 110 PHYRETRAIN.retrain start resp
  1'b1 // 111 TRAINERROR Entry resp
};

// MsgInfo / data bits the spec defines (1 = defined). Undefined bits must be sent as 0.
localparam bit [15:0] CAT_INFO_MASK [CAT_N] = '{
  16'h0000, //   0 LinkMgmt.RDI.Req.Active
  16'h0000, //   1 Rx Init D to C sweep done with results
  16'h0000, //   2 LFSR_clear_error req
  16'h0000, //   3 Tx Init D to C results req
  16'hFFFF, //   4 Start Tx Init D to C eye sweep req
  16'h0000, //   5 End Tx Init D to C eye sweep req
  16'h0000, //   6 Rx Init D to C results req
  16'h0000, //   7 Start Rx Init D to C eye sweep resp
  16'h0000, //   8 End Rx Init D to C eye sweep resp
  16'h000F, //   9 SBINIT out of Reset
  16'h0000, //  10 SBINIT done req
  16'h0000, //  11 MBINIT.PARAM configuration req
  16'h0000, //  12 MBINIT.CAL Done req
  16'h0000, //  13 MBINIT.REPAIRCLK init req
  16'h0000, //  14 MBINIT.REPAIRCLK result req
  16'h0000, //  15 MBINIT.REPAIRCLK done req
  16'h0000, //  16 MBINIT.REPAIRVAL init req
  16'h0000, //  17 MBINIT.REPAIRVAL result req
  16'h0000, //  18 MBINIT.REPAIRVAL done req
  16'h0000, //  19 MBINIT.REVERSALMB init req
  16'h0000, //  20 MBINIT.REVERSALMB clear error req
  16'h0000, //  21 MBINIT.REVERSALMB result req
  16'h0000, //  22 MBINIT.REVERSALMB done req
  16'h0000, //  23 MBINIT.REPAIRMB start req
  16'h0000, //  24 MBINIT.REPAIRMB end req
  16'h0007, //  25 MBINIT.REPAIRMB apply degrade req
  16'h0000, //  26 MBTRAIN.VALVREF start req
  16'h0000, //  27 MBTRAIN.VALVREF end req
  16'h0000, //  28 MBTRAIN.DATAVREF start req
  16'h0000, //  29 MBTRAIN.DATAVREF end req
  16'h0000, //  30 MBTRAIN.SPEEDIDLE done req
  16'h0000, //  31 MBTRAIN.TXSELFCAL Done req
  16'h0000, //  32 MBTRAIN.RXCLKCAL start req
  16'h0000, //  33 MBTRAIN.RXCLKCAL done req
  16'h0000, //  34 MBTRAIN.VALTRAINCENTER start req
  16'h0000, //  35 MBTRAIN.VALTRAINCENTER done req
  16'h0000, //  36 MBTRAIN.VALTRAINVREF start req
  16'h0000, //  37 MBTRAIN.VALTRAINVREF done req
  16'h0000, //  38 MBTRAIN.DATATRAINCENTER1 start req
  16'h0000, //  39 MBTRAIN.DATATRAINCENTER1 end req
  16'h0000, //  40 MBTRAIN.DATATRAINVREF start req
  16'h0000, //  41 MBTRAIN.DATATRAINVREF end req
  16'h0000, //  42 MBTRAIN.RXDESKEW start req
  16'h0000, //  43 MBTRAIN.RXDESKEW end req
  16'h0000, //  44 MBTRAIN.DATATRAINCENTER2 start req
  16'h0000, //  45 MBTRAIN.DATATRAINCENTER2 end req
  16'h0000, //  46 MBTRAIN.LINKSPEED start req
  16'h0000, //  47 MBTRAIN.LINKSPEED error req
  16'h0000, //  48 MBTRAIN.LINKSPEED exit to repair req
  16'h0000, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  16'h0000, //  50 MBTRAIN.LINKSPEED done req
  16'h0000, //  51 MBTRAIN.REPAIR init req
  16'h0000, //  52 MBTRAIN.REPAIR end req
  16'h0007, //  53 MBTRAIN.REPAIR Apply degrade req
  16'h0000, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  16'h0007, //  55 PHYRETRAIN.retrain start req
  16'h0000, //  56 TRAINERROR Entry req
  16'h0000, //  57 LinkMgmt.RDI.Rsp.Active
  16'hFFFF, //  58 Start Rx Init D to C eye sweep req
  16'h0000, //  59 End Rx Init D to C eye sweep req
  16'h0000, //  60 LFSR_clear_error resp
  16'h003F, //  61 Tx Init D to C results resp
  16'h0000, //  62 Start Tx Init D to C eye sweep resp
  16'h0000, //  63 End Tx Init D to C eye sweep resp
  16'h003F, //  64 Rx Init D to C results resp
  16'h0000, //  65 SBINIT done resp
  16'h0000, //  66 MBINIT.PARAM configuration resp
  16'h0000, //  67 MBINIT.CAL Done resp
  16'h0000, //  68 MBINIT.REPAIRCLK init resp
  16'h000F, //  69 MBINIT.REPAIRCLK result resp
  16'h0000, //  70 MBINIT.REPAIRCLK done resp
  16'h0000, //  71 MBINIT.REPAIRVAL init resp
  16'h0003, //  72 MBINIT.REPAIRVAL result resp
  16'h0000, //  73 MBINIT.REPAIRVAL done resp
  16'h0000, //  74 MBINIT.REVERSALMB init resp
  16'h0000, //  75 MBINIT.REVERSALMB clear error resp
  16'h000F, //  76 MBINIT.REVERSALMB result resp
  16'h0000, //  77 MBINIT.REVERSALMB done resp
  16'h0000, //  78 MBINIT.REPAIRMB start resp
  16'h0000, //  79 MBINIT.REPAIRMB end resp
  16'h0000, //  80 MBINIT.REPAIRMB apply degrade resp
  16'h0000, //  81 MBTRAIN.VALVREF start resp
  16'h0000, //  82 MBTRAIN.VALVREF end resp
  16'h0000, //  83 MBTRAIN.DATAVREF start resp
  16'h0000, //  84 MBTRAIN.DATAVREF end resp
  16'h0000, //  85 MBTRAIN.SPEEDIDLE done resp
  16'h0000, //  86 MBTRAIN.TXSELFCAL Done resp
  16'h0000, //  87 MBTRAIN.RXCLKCAL start resp
  16'h0000, //  88 MBTRAIN.RXCLKCAL done resp
  16'h0000, //  89 MBTRAIN.VALTRAINCENTER start resp
  16'h0000, //  90 MBTRAIN.VALTRAINCENTER done resp
  16'h0000, //  91 MBTRAIN.VALTRAINVREF start resp
  16'h0000, //  92 MBTRAIN.VALTRAINVREF done resp
  16'h0000, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  16'h0000, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  16'h0000, //  95 MBTRAIN.DATATRAINVREF start resp
  16'h0000, //  96 MBTRAIN.DATATRAINVREF end resp
  16'h0000, //  97 MBTRAIN.RXDESKEW start resp
  16'h0000, //  98 MBTRAIN.RXDESKEW end resp
  16'h0000, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  16'h0000, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  16'h0000, // 101 MBTRAIN.LINKSPEED start resp
  16'h0000, // 102 MBTRAIN.LINKSPEED error resp
  16'h0000, // 103 MBTRAIN.LINKSPEED exit to repair resp
  16'h0000, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  16'h0000, // 105 MBTRAIN.LINKSPEED done resp
  16'h0000, // 106 MBTRAIN.REPAIR init resp
  16'h0000, // 107 MBTRAIN.REPAIR end resp
  16'h0000, // 108 MBTRAIN.REPAIR Apply degrade resp
  16'h0000, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  16'h0007, // 110 PHYRETRAIN.retrain start resp
  16'h0000 // 111 TRAINERROR Entry resp
};

localparam bit [63:0] CAT_DATA_MASK [CAT_N] = '{
  64'h0000_0000_0000_0000, //   0 LinkMgmt.RDI.Req.Active
  64'h0000_0000_0000_FFFF, //   1 Rx Init D to C sweep done with results
  64'h0000_0000_0000_0000, //   2 LFSR_clear_error req
  64'h0000_0000_0000_0000, //   3 Tx Init D to C results req
  64'h0FFF_FFFF_FFFF_FFFF, //   4 Start Tx Init D to C eye sweep req
  64'h0000_0000_0000_0000, //   5 End Tx Init D to C eye sweep req
  64'h0000_0000_0000_0000, //   6 Rx Init D to C results req
  64'h0000_0000_0000_0000, //   7 Start Rx Init D to C eye sweep resp
  64'h0000_0000_0000_0000, //   8 End Rx Init D to C eye sweep resp
  64'h0000_0000_0000_0000, //   9 SBINIT out of Reset
  64'h0000_0000_0000_0000, //  10 SBINIT done req
  64'h0000_0000_0000_FFFF, //  11 MBINIT.PARAM configuration req
  64'h0000_0000_0000_0000, //  12 MBINIT.CAL Done req
  64'h0000_0000_0000_0000, //  13 MBINIT.REPAIRCLK init req
  64'h0000_0000_0000_0000, //  14 MBINIT.REPAIRCLK result req
  64'h0000_0000_0000_0000, //  15 MBINIT.REPAIRCLK done req
  64'h0000_0000_0000_0000, //  16 MBINIT.REPAIRVAL init req
  64'h0000_0000_0000_0000, //  17 MBINIT.REPAIRVAL result req
  64'h0000_0000_0000_0000, //  18 MBINIT.REPAIRVAL done req
  64'h0000_0000_0000_0000, //  19 MBINIT.REVERSALMB init req
  64'h0000_0000_0000_0000, //  20 MBINIT.REVERSALMB clear error req
  64'h0000_0000_0000_0000, //  21 MBINIT.REVERSALMB result req
  64'h0000_0000_0000_0000, //  22 MBINIT.REVERSALMB done req
  64'h0000_0000_0000_0000, //  23 MBINIT.REPAIRMB start req
  64'h0000_0000_0000_0000, //  24 MBINIT.REPAIRMB end req
  64'h0000_0000_0000_0000, //  25 MBINIT.REPAIRMB apply degrade req
  64'h0000_0000_0000_0000, //  26 MBTRAIN.VALVREF start req
  64'h0000_0000_0000_0000, //  27 MBTRAIN.VALVREF end req
  64'h0000_0000_0000_0000, //  28 MBTRAIN.DATAVREF start req
  64'h0000_0000_0000_0000, //  29 MBTRAIN.DATAVREF end req
  64'h0000_0000_0000_0000, //  30 MBTRAIN.SPEEDIDLE done req
  64'h0000_0000_0000_0000, //  31 MBTRAIN.TXSELFCAL Done req
  64'h0000_0000_0000_0000, //  32 MBTRAIN.RXCLKCAL start req
  64'h0000_0000_0000_0000, //  33 MBTRAIN.RXCLKCAL done req
  64'h0000_0000_0000_0000, //  34 MBTRAIN.VALTRAINCENTER start req
  64'h0000_0000_0000_0000, //  35 MBTRAIN.VALTRAINCENTER done req
  64'h0000_0000_0000_0000, //  36 MBTRAIN.VALTRAINVREF start req
  64'h0000_0000_0000_0000, //  37 MBTRAIN.VALTRAINVREF done req
  64'h0000_0000_0000_0000, //  38 MBTRAIN.DATATRAINCENTER1 start req
  64'h0000_0000_0000_0000, //  39 MBTRAIN.DATATRAINCENTER1 end req
  64'h0000_0000_0000_0000, //  40 MBTRAIN.DATATRAINVREF start req
  64'h0000_0000_0000_0000, //  41 MBTRAIN.DATATRAINVREF end req
  64'h0000_0000_0000_0000, //  42 MBTRAIN.RXDESKEW start req
  64'h0000_0000_0000_0000, //  43 MBTRAIN.RXDESKEW end req
  64'h0000_0000_0000_0000, //  44 MBTRAIN.DATATRAINCENTER2 start req
  64'h0000_0000_0000_0000, //  45 MBTRAIN.DATATRAINCENTER2 end req
  64'h0000_0000_0000_0000, //  46 MBTRAIN.LINKSPEED start req
  64'h0000_0000_0000_0000, //  47 MBTRAIN.LINKSPEED error req
  64'h0000_0000_0000_0000, //  48 MBTRAIN.LINKSPEED exit to repair req
  64'h0000_0000_0000_0000, //  49 MBTRAIN.LINKSPEED exit to speed degrade req
  64'h0000_0000_0000_0000, //  50 MBTRAIN.LINKSPEED done req
  64'h0000_0000_0000_0000, //  51 MBTRAIN.REPAIR init req
  64'h0000_0000_0000_0000, //  52 MBTRAIN.REPAIR end req
  64'h0000_0000_0000_0000, //  53 MBTRAIN.REPAIR Apply degrade req
  64'h0000_0000_0000_0000, //  54 MBTRAIN.LINKSPEED exit to phy retrain req
  64'h0000_0000_0000_0000, //  55 PHYRETRAIN.retrain start req
  64'h0000_0000_0000_0000, //  56 TRAINERROR Entry req
  64'h0000_0000_0000_0000, //  57 LinkMgmt.RDI.Rsp.Active
  64'h0FFF_FFFF_FFFF_FFFF, //  58 Start Rx Init D to C eye sweep req
  64'h0000_0000_0000_0000, //  59 End Rx Init D to C eye sweep req
  64'h0000_0000_0000_0000, //  60 LFSR_clear_error resp
  64'hFFFF_FFFF_FFFF_FFFF, //  61 Tx Init D to C results resp
  64'h0000_0000_0000_0000, //  62 Start Tx Init D to C eye sweep resp
  64'h0000_0000_0000_0000, //  63 End Tx Init D to C eye sweep resp
  64'hFFFF_FFFF_FFFF_FFFF, //  64 Rx Init D to C results resp
  64'h0000_0000_0000_0000, //  65 SBINIT done resp
  64'h0000_0000_0000_C60F, //  66 MBINIT.PARAM configuration resp
  64'h0000_0000_0000_0000, //  67 MBINIT.CAL Done resp
  64'h0000_0000_0000_0000, //  68 MBINIT.REPAIRCLK init resp
  64'h0000_0000_0000_0000, //  69 MBINIT.REPAIRCLK result resp
  64'h0000_0000_0000_0000, //  70 MBINIT.REPAIRCLK done resp
  64'h0000_0000_0000_0000, //  71 MBINIT.REPAIRVAL init resp
  64'h0000_0000_0000_0000, //  72 MBINIT.REPAIRVAL result resp
  64'h0000_0000_0000_0000, //  73 MBINIT.REPAIRVAL done resp
  64'h0000_0000_0000_0000, //  74 MBINIT.REVERSALMB init resp
  64'h0000_0000_0000_0000, //  75 MBINIT.REVERSALMB clear error resp
  64'hFFFF_FFFF_FFFF_FFFF, //  76 MBINIT.REVERSALMB result resp
  64'h0000_0000_0000_0000, //  77 MBINIT.REVERSALMB done resp
  64'h0000_0000_0000_0000, //  78 MBINIT.REPAIRMB start resp
  64'h0000_0000_0000_0000, //  79 MBINIT.REPAIRMB end resp
  64'h0000_0000_0000_0000, //  80 MBINIT.REPAIRMB apply degrade resp
  64'h0000_0000_0000_0000, //  81 MBTRAIN.VALVREF start resp
  64'h0000_0000_0000_0000, //  82 MBTRAIN.VALVREF end resp
  64'h0000_0000_0000_0000, //  83 MBTRAIN.DATAVREF start resp
  64'h0000_0000_0000_0000, //  84 MBTRAIN.DATAVREF end resp
  64'h0000_0000_0000_0000, //  85 MBTRAIN.SPEEDIDLE done resp
  64'h0000_0000_0000_0000, //  86 MBTRAIN.TXSELFCAL Done resp
  64'h0000_0000_0000_0000, //  87 MBTRAIN.RXCLKCAL start resp
  64'h0000_0000_0000_0000, //  88 MBTRAIN.RXCLKCAL done resp
  64'h0000_0000_0000_0000, //  89 MBTRAIN.VALTRAINCENTER start resp
  64'h0000_0000_0000_0000, //  90 MBTRAIN.VALTRAINCENTER done resp
  64'h0000_0000_0000_0000, //  91 MBTRAIN.VALTRAINVREF start resp
  64'h0000_0000_0000_0000, //  92 MBTRAIN.VALTRAINVREF done resp
  64'h0000_0000_0000_0000, //  93 MBTRAIN.DATATRAINCENTER1 start resp
  64'h0000_0000_0000_0000, //  94 MBTRAIN.DATATRAINCENTER1 end resp
  64'h0000_0000_0000_0000, //  95 MBTRAIN.DATATRAINVREF start resp
  64'h0000_0000_0000_0000, //  96 MBTRAIN.DATATRAINVREF end resp
  64'h0000_0000_0000_0000, //  97 MBTRAIN.RXDESKEW start resp
  64'h0000_0000_0000_0000, //  98 MBTRAIN.RXDESKEW end resp
  64'h0000_0000_0000_0000, //  99 MBTRAIN.DATATRAINCENTER2 start resp
  64'h0000_0000_0000_0000, // 100 MBTRAIN.DATATRAINCENTER2 end resp
  64'h0000_0000_0000_0000, // 101 MBTRAIN.LINKSPEED start resp
  64'h0000_0000_0000_0000, // 102 MBTRAIN.LINKSPEED error resp
  64'h0000_0000_0000_0000, // 103 MBTRAIN.LINKSPEED exit to repair resp
  64'h0000_0000_0000_0000, // 104 MBTRAIN.LINKSPEED exit to speed degrade resp
  64'h0000_0000_0000_0000, // 105 MBTRAIN.LINKSPEED done resp
  64'h0000_0000_0000_0000, // 106 MBTRAIN.REPAIR init resp
  64'h0000_0000_0000_0000, // 107 MBTRAIN.REPAIR end resp
  64'h0000_0000_0000_0000, // 108 MBTRAIN.REPAIR Apply degrade resp
  64'h0000_0000_0000_0000, // 109 MBTRAIN.LINKSPEED exit to phy retrain resp
  64'h0000_0000_0000_0000, // 110 PHYRETRAIN.retrain start resp
  64'h0000_0000_0000_0000 // 111 TRAINERROR Entry resp
};

// Spec-defined messages the RTL does not decode (for ING_19 / ING_20).
localparam bit [20:0] CAT_UNIMPL_KEY [CAT_UNIMPL_N] = '{
  21'h000012, //   0 Nop.Crd
  21'h00201B, //   1 AdvCap.Adapter
  21'h00203B, //   2 AdvCap.CXL
  21'h00205B, //   3 MultiProtAdvCap.Adapter
  21'h002092, //   4 LinkMgmt.RDI.Req.L1
  21'h002112, //   5 LinkMgmt.RDI.Req.L2
  21'h002132, //   6 LinkMgmt.RDI.Req.LinkReset
  21'h002152, //   7 LinkMgmt.RDI.Req.LinkError
  21'h002172, //   8 LinkMgmt.RDI.Req.Retrain
  21'h002192, //   9 LinkMgmt.RDI.Req.Disable
  21'h00401B, //  10 FinCap.Adapter
  21'h00403B, //  11 FinCap.CXL
  21'h004052, //  12 LinkMgmt.RDI.Rsp.PMNAK
  21'h00405B, //  13 MultiProtFinCap.Adapter
  21'h004092, //  14 LinkMgmt.RDI.Rsp.L1
  21'h004112, //  15 LinkMgmt.RDI.Rsp.L2
  21'h004132, //  16 LinkMgmt.RDI.Rsp.LinkReset
  21'h004152, //  17 LinkMgmt.RDI.Rsp.LinkError
  21'h004172, //  18 LinkMgmt.RDI.Rsp.Retrain
  21'h004192, //  19 LinkMgmt.RDI.Rsp.Disable
  21'h006032, //  20 LinkMgmt.Adapter0.Req.Active
  21'h006092, //  21 LinkMgmt.Adapter0.Req.L1
  21'h006112, //  22 LinkMgmt.Adapter0.Req.L2
  21'h006132, //  23 LinkMgmt.Adapter0.Req.LinkReset
  21'h006192, //  24 LinkMgmt.Adapter0.Req.Disable
  21'h008032, //  25 LinkMgmt.Adapter0.Rsp.Active
  21'h008052, //  26 LinkMgmt.Adapter0.Rsp.PMNAK
  21'h008092, //  27 LinkMgmt.Adapter0.Rsp.L1
  21'h008112, //  28 LinkMgmt.Adapter0.Rsp.L2
  21'h008132, //  29 LinkMgmt.Adapter0.Rsp.LinkReset
  21'h008192, //  30 LinkMgmt.Adapter0.Rsp.Disable
  21'h00A032, //  31 LinkMgmt.Adapter1.Req.Active
  21'h00A092, //  32 LinkMgmt.Adapter1.Req.L1
  21'h00A112, //  33 LinkMgmt.Adapter1.Req.L2
  21'h00A132, //  34 LinkMgmt.Adapter1.Req.LinkReset
  21'h00A192, //  35 LinkMgmt.Adapter1.Req.Disable
  21'h00C032, //  36 LinkMgmt.Adapter1.Rsp.Active
  21'h00C052, //  37 LinkMgmt.Adapter1.Rsp.PMNAK
  21'h00C092, //  38 LinkMgmt.Adapter1.Rsp.L1
  21'h00C112, //  39 LinkMgmt.Adapter1.Rsp.L2
  21'h00C132, //  40 LinkMgmt.Adapter1.Rsp.LinkReset
  21'h00C192, //  41 LinkMgmt.Adapter1.Rsp.Disable
  21'h00E012, //  42 ParityFeature.Req
  21'h010012, //  43 ParityFeature.Ack
  21'h010032, //  44 ParityFeature.Nak
  21'h012012, //  45 ErrMsg.Correctable
  21'h012032, //  46 ErrMsg.Non-Fatal
  21'h012052, //  47 ErrMsg.Fatal
  21'h10A03B, //  48 Start Tx Init D to C point test req
  21'h10A092, //  49 End Tx Init D to C point test req
  21'h10A0FB, //  50 Start Rx Init D to C point test req
  21'h10A112, //  51 Rx Init D to C Tx Count Done req
  21'h10A132, //  52 End Rx Init D to C point test req
  21'h114032, //  53 Start Tx Init D to C point test resp
  21'h114092, //  54 End Tx Init D to C point test resp
  21'h1140F2, //  55 Start Rx Init D to C point test resp
  21'h114112, //  56 Rx Init D to C Tx Count Done resp
  21'h114132, //  57 End Rx Init D to C point test resp
  21'h14A03B, //  58 MBINIT.PARAM SBFE req
  21'h14A0B2, //  59 MBINIT.REPAIRCLK apply repair req
  21'h14A0D2, //  60 MBINIT.REPAIRCLK check repair init req
  21'h14A0F2, //  61 MBINIT.REPAIRCLK check results req
  21'h14A172, //  62 MBINIT.REPAIRVAL apply repair req
  21'h14A25B, //  63 MBINIT.REPAIRMB Apply repair req
  21'h15403B, //  64 MBINIT.PARAM SBFE resp
  21'h1540B2, //  65 MBINIT.REPAIRCLK apply repair resp
  21'h1540D2, //  66 MBINIT.REPAIRCLK check repair init resp
  21'h1540F2, //  67 MBINIT.REPAIRCLK check results resp
  21'h154172, //  68 MBINIT.REPAIRVAL apply repair resp
  21'h154252, //  69 MBINIT.REPAIRMB Apply repair resp
  21'h16A39B, //  70 MBTRAIN.REPAIR Apply repair req
  21'h16A412, //  71 MBTRAIN.RXDESKEW exit to DATATRAINCENTER1 req
  21'h16A432, //  72 MBTRAIN.RXCLKCAL TCKN_L shift req
  21'h16A452, //  73 RECAL.track tx adjust req
  21'h174352, //  74 MBTRAIN.LINKSPEED multi-module disable module resp
  21'h174392, //  75 MBTRAIN.REPAIR Apply repair resp
  21'h174412, //  76 MBTRAIN.RXDESKEW exit to DATATRAINCENTER1 resp
  21'h174432, //  77 MBTRAIN.RXCLKCAL TCKN_L shift resp
  21'h174452, //  78 RECAL.track tx adjust resp
  21'h1AA012, //  79 RECAL.track pattern init req
  21'h1AA032, //  80 RECAL.track pattern done req
  21'h1B4012, //  81 RECAL.track pattern init resp
  21'h1B4032 //  82 RECAL.track pattern done resp
};
