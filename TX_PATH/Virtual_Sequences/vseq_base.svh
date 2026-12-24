// scenario 1: Default Flow without any loops or returns to previous states
// ---------------------------------------------------------------------------
// RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
// -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> MBTRAIN.RXCLKCAL
// -> MBTRAIN.VALTRAINCENTER -> MBTRAIN.VALTRAINVREF -> MBTRAIN.DATATRAINCENTER1
// -> MBTRAIN.DATATRAINVREF -> MBTRAIN.RXDESKEW -> MBTRAIN.DATATRAINCENTER2
// -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
class vseq_base extends uvm_sequence #(uvm_sequence_item);
    `uvm_object_utils(vseq_base)

    typedef sqr_pool #(uvm_sequencer_base) sqr_pool_type;

    uvm_sequencer_base rdi_sqr;
    uvm_sequencer_base ltsm_sqr;
    sqr_pool_type sqrs = sqr_pool_type::get_global_pool();

    ltsm_reset_seq                                  reset_seq;
    ltsm_sbinit_to_mbinit_seq                       sbinit_mbinit_seq;
    ltsm_mbtrain_valvref_datavref_seq               mbtrain_valvref_datavref_seq;
    ltsm_mbtrain_speedidle_seq                      mbtrain_speedidle_seq;
    ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq  mbtrain_txselfcal_to_datatrainCenter2_seq;
    ltsm_mbtrain_linkspeed_to_linkinit_seq          mbtrain_linkspeed_to_linkinit_seq ;
    ltsm_mbtrain_linkspeed_to_phyretrain_seq        mbtrain_linkspeed_to_phyretrain_seq ;
    ltsm_mbtrain_linkspeed_to_repair_seq            mbtrain_linkspeed_to_repair_seq ;
    ltsm_mbtrain_linkspeed_to_speedidle_seq         mbtrain_linkspeed_to_speedidle_seq ;
    ltsm_mbtrain_repair_seq                         mbtrain_repair_seq;
    ltsm_phyretrain_seq                             phyretrain_seq;
    ltsm_trainerror_seq                             trainerror_seq;
    ltsm_l1_seq                                     l1_seq;
    ltsm_active_seq                                 active_seq;
    rdi_back2back_seq                               b2b_seq;
    rdi_handshake_seq                               handshake_seq;
    rdi_illegal_map_seq                             illegal_map_seq;
    rdi_single_flit_seq                             single_flit_seq;
    rdi_non_active_seq                              non_active_seq;
    rdi_timing_variants_seq                         timing_variants_seq;
    
    function new(string name = "vseq_base");
        super.new(name);
    endfunction

    function void set_sqr_handles();
        rdi_sqr  = sqrs.get("rdi_sqr");
        ltsm_sqr = sqrs.get("ltsm_sqr");
        if(rdi_sqr == null || ltsm_sqr == null)
            `uvm_fatal("sqr_handles","sqr handles are null")
    endfunction

    task init_ltsm_common_sequences();
        reset_seq                                 = ltsm_reset_seq::type_id::create("reset_seq");
        sbinit_mbinit_seq                         = ltsm_sbinit_to_mbinit_seq::type_id::create("sbinit_mbinit_seq");
        mbtrain_valvref_datavref_seq              = ltsm_mbtrain_valvref_datavref_seq::type_id::create("mbtrain_valvref_datavref_seq");
        mbtrain_speedidle_seq                     = ltsm_mbtrain_speedidle_seq::type_id::create("mbtrain_speedidle_seq");
        mbtrain_txselfcal_to_datatrainCenter2_seq = ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq::type_id::create("mbtrain_txselfcal_to_datatrainCenter2_seq");
        mbtrain_linkspeed_to_linkinit_seq         = ltsm_mbtrain_linkspeed_to_linkinit_seq::type_id::create("mbtrain_linkspeed_to_linkinit_seq");
        active_seq                                = ltsm_active_seq::type_id::create("active_seq");
    endtask

    task init_rdi_sequences();
        b2b_seq                                   = rdi_back2back_seq::type_id::create("b2b_seq");
        handshake_seq                             = rdi_handshake_seq::type_id::create("handshake_seq");
        illegal_map_seq                           = rdi_illegal_map_seq::type_id::create("illegal_map_seq");
        single_flit_seq                           = rdi_single_flit_seq::type_id::create("single_flit_seq");
        non_active_seq                            = rdi_non_active_seq::type_id::create("non_active_seq");
        timing_variants_seq                       = rdi_timing_variants_seq::type_id::create("timing_variants_seq");
    endtask

    // Override this in derived virtual sequences for scenario-specific steps
    virtual task run_middle();
    endtask
    
    // Override this in derived virtual sequences for scenario-specific steps in active
    virtual task run_active();
    endtask

    task body();
        set_sqr_handles();
        init_ltsm_common_sequences();
        init_rdi_sequences();
        reset_seq.start(ltsm_sqr);
        sbinit_mbinit_seq.start(ltsm_sqr);
        mbtrain_valvref_datavref_seq.start(ltsm_sqr);
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);

        run_middle();

        mbtrain_linkspeed_to_linkinit_seq.start(ltsm_sqr);
        active_seq.start(ltsm_sqr);
        run_active();
    endtask
endclass
