//----------------------------------------------------------------------
// This File: trans1.svh
// Author:    cliff.cummings@paradigm-works.com
// SPDX-License-Identifier: MIT
//
// Includes do_copy() / do_compare() templated version of transaction
//----------------------------------------------------------------------

class rdi_seq_item extends uvm_sequence_item;
  `uvm_object_utils(rdi_seq_item)

  typedef enum {
    FLIT_RANDOM,
    FLIT_ALL_ZEROS,
    FLIT_ALL_ONES,
    FLIT_ALT_AA,
    FLIT_ALT_55,
    FLIT_INC_BYTES
  } flit_pattern_e;

  localparam logic [2047:0] INC_BYTES_FLIT = 2048'hFF_FE_FD_FC_FB_FA_F9_F8_F7_F6_F5_F4_F3_F2_F1_F0_EF_EE_ED_EC_EB_EA_E9_E8_E7_E6_E5_E4_E3_E2_E1_E0_DF_DE_DD_DC_DB_DA_D9_D8_D7_D6_D5_D4_D3_D2_D1_D0_CF_CE_CD_CC_CB_CA_C9_C8_C7_C6_C5_C4_C3_C2_C1_C0_BF_BE_BD_BC_BB_BA_B9_B8_B7_B6_B5_B4_B3_B2_B1_B0_AF_AE_AD_AC_AB_AA_A9_A8_A7_A6_A5_A4_A3_A2_A1_A0_9F_9E_9D_9C_9B_9A_99_98_97_96_95_94_93_92_91_90_8F_8E_8D_8C_8B_8A_89_88_87_86_85_84_83_82_81_80_7F_7E_7D_7C_7B_7A_79_78_77_76_75_74_73_72_71_70_6F_6E_6D_6C_6B_6A_69_68_67_66_65_64_63_62_61_60_5F_5E_5D_5C_5B_5A_59_58_57_56_55_54_53_52_51_50_4F_4E_4D_4C_4B_4A_49_48_47_46_45_44_43_42_41_40_3F_3E_3D_3C_3B_3A_39_38_37_36_35_34_33_32_31_30_2F_2E_2D_2C_2B_2A_29_28_27_26_25_24_23_22_21_20_1F_1E_1D_1C_1B_1A_19_18_17_16_15_14_13_12_11_10_0F_0E_0D_0C_0B_0A_09_08_07_06_05_04_03_02_01_00;

  // logic i_reset;
  rand logic                   i_lp_irdy;
  rand logic                   i_lp_valid;
  rand logic          [2047:0] i_lp_data;
  rand flit_pattern_e          flit_pat;
  logic                        i_reset;
  logic               [   2:0] i_lane_map_code;
  logic                        o_pl_trdy;

  constraint c_flit_dist {
    soft flit_pat dist {
      FLIT_RANDOM    :/ 70,
      FLIT_ALL_ZEROS :/ 6,
      FLIT_ALL_ONES  :/ 6,
      FLIT_ALT_AA    :/ 6,
      FLIT_ALT_55    :/ 6,
      FLIT_INC_BYTES :/ 6
    };
  }

  constraint c_flit_data {
    solve flit_pat before i_lp_data;
    (flit_pat == FLIT_ALL_ZEROS) -> soft i_lp_data == '0;
    (flit_pat == FLIT_ALL_ONES) -> soft i_lp_data == '1;
    (flit_pat == FLIT_ALT_AA) -> soft i_lp_data == {256{8'hAA}};
    (flit_pat == FLIT_ALT_55) -> soft i_lp_data == {256{8'h55}};
    (flit_pat == FLIT_INC_BYTES) -> soft i_lp_data == INC_BYTES_FLIT;
  }

  function new(string name = "rdi_seq_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    rdi_seq_item tr;
    if (!$cast(tr, rhs)) `uvm_fatal("rdi_seq_item", "ILLEGAL do_copy() cast")
    super.do_copy(rhs);
    i_reset = tr.i_reset;
    i_lp_irdy = tr.i_lp_irdy;
    i_lp_valid = tr.i_lp_valid;
    i_lane_map_code = tr.i_lane_map_code;
    i_lp_data = tr.i_lp_data;
    flit_pat = tr.flit_pat;
    o_pl_trdy = tr.o_pl_trdy;
  endfunction

  function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    rdi_seq_item tr;
    bit    eq;
    if (!$cast(tr, rhs)) `uvm_fatal("rdi_seq_item", "ILLEGAL do_compare() cast")
    eq = super.do_compare(rhs, comparer);
    eq &= (o_pl_trdy === tr.o_pl_trdy);
    return (eq);
  endfunction

  function bit do_deep_compare(uvm_object rhs, uvm_comparer comparer);
    rdi_seq_item tr;
    bit eq;
    if (!$cast(tr, rhs)) `uvm_fatal("rdi_seq_item", "ILLEGAL do_compare() cast")

    eq = super.do_compare(rhs, comparer);
    eq&= (i_lp_irdy === tr.i_lp_irdy &&
          i_lp_valid === tr.i_lp_valid &&
          i_lane_map_code === tr.i_lane_map_code &&
          i_lp_data === tr.i_lp_data&&
          i_reset === tr.i_reset&&
          o_pl_trdy === tr.o_pl_trdy);

    return eq;

  endfunction
  virtual function string input2string();
    return ($sformatf(
        "i_reset=%b, i_lane_map_code=%b, i_lp_irdy=%b, i_lp_valid=%b, i_lp_data=%h",
        i_reset,
        i_lane_map_code,
        i_lp_irdy,
        i_lp_valid,
        i_lp_data
    ));
  endfunction

  virtual function string output2string();
    return ($sformatf("o_pl_trd=%b", o_pl_trdy));
  endfunction

  virtual function string convert2string();
    return ({input2string(), "  ", output2string()});
  endfunction
endclass
