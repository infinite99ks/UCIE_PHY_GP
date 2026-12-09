function link_seq_item sb_predictor::sb_calc_exp(ltsm_seq_item ltsm_tr); 
    // declare static state variables that need 
    // to be saved between function calls
    static ltsm_encodings_e last_state_enc;
    static ltsm_encodings_e parent_state_enc;

    static logic [15:0] ex_dout;
    static logic [link_seq_item::pNUM_LANES-1:0] o_data_out;
	static logic                      o_clk_p;
	static logic                      o_clk_n;
	static logic                      o_track;
	static logic                      o_valid;
	static logic 					  o_tx_done;
    
    link_seq_item expected = link_seq_item::type_id::create("expected");
    //---------------------------
    `uvm_info("CALC #1", ltsm_tr.convert2string(), UVM_FULL)

    // copy all sampled inputs & outputs
    //expected.copy(ltsm_tr);

    // calculate the expected output values
    // if      (!expected.rst_n) ex_dout = '0;
    // else                  ex_dout = expected.din;

    // overwrite the expected outputs with the calculated 
    //           expected output values
    //expected.dout = ex_dout;
    `uvm_info("CALC #2", expected.convert2string(), UVM_FULL)
    return(expected);
endfunction

//===============================================
// helper function to calculate correct impedance
//===============================================
function automatic void calc_impedance(ltsm_seq_item ltsm_tr, link_seq_item expected);
        ltsm_encodings_e current_enc = ltsm_tr.i_tx_encoding;
        
        case (current_enc)
            ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL,
            ENC_MBTRAIN_TXSELFCAL, ENC_TRAINERROR, ENC_L1: begin
                expected.o_data_out = 'z;
                expected.o_clk_p    = 'z;
                expected.o_clk_n    = 'z;
                expected.o_track    = 'z;
                expected.o_valid    = 'z;
                expected.o_tx_done  = 1'b0;
            end
            default: ;
        endcase
endfunction