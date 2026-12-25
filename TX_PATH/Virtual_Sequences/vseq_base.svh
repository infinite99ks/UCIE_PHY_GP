// scenario 1: Default Flow without any loops or returns to previous states
// ---------------------------------------------------------------------------
// scenario 2: MBTRAIN.LINKSPEED -> MBTRAIN.REPAIR -> MBTRAIN.TXSELFCAL loop
// ---------------------------------------------------------------------------
    // RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
    // -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2 
    // MBTRAIN.LINKSPEED -> MBTRAIN.REPAIR -> re-enters MBTRAIN.TXSELFCAL
    // -> MBTRAIN.RXCLKCAL -> ... -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
// scenario 3: MBTRAIN.LINKSPEED -> MBTRAIN.SPEEDIDLE Loop (Speed Degradation loop)
// ---------------------------------------------------------------------------
    // RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
    // -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2
    // -> MBTRAIN.LINKSPEED -> re-enters MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL
    // -> ... -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
// scenario 4: MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.SPEEDIDLE Loop
// ---------------------------------------------------------------------------
    // RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
    // -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2
    // MBTRAIN.LINKSPEED -> PHYRETRAIN -> re-enters (MBTRAIN.SPEEDIDLE)
    // -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
// scenario 5: MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.TXSELFCAL Loop
// --------------------------------------------------------------------------------------
    // RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN ... -> MBTRAIN.LINKSPEED -> PHYRETRAIN 
    // -> re-enters (MBTRAIN.TXSELFCAL) -> MBTRAIN.RXCLKCAL -> ... -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
// scenario 6: MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.REPAIR -> MBTRAIN.TXSELFCAL Loop
// --------------------------------------------------------------------------------------
    // RESET -> SBINIT -> MBINIT -> ....-> MBTRAIN.LINKSPEED -> PHYRETRAIN -> re-enters MBTRAIN (at MBTRAIN.REPAIR)
    // -> MBTRAIN.TXSELFCAL -> MBTRAIN.RXCLKCAL -> ...-> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// --------------------------------------------------------------------------------------
// scenario 7: MBTRAIN.LINKSPEED -> PHYRETRAIN -> L1 -> MBTRAIN.SPEEDIDLE Loop
//--------------------------------------------------------------------------------------
    // RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
    // -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2
    // ->  MBTRAIN.LINKSPEED -> PHYRETRAIN -> L1 -> re-enters (MBTRAIN.SPEEDIDLE)
    // -> MBTRAIN.TXSELFCAL -> MBTRAIN.RXCLKCAL -> ... -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
//--------------------------------------------------------------------------------------
//Normal ACTIVE RDI traffic flow (TX-IO-01, 03..12, 14, 16; TX-PATH42..46)
// ---------------------------------------------------------------------------
// Uses vseq_base default bring-up (RESET -> ... -> LINKINIT -> ACTIVE), then
// overrides run_active() to run progressive RDI traffic on rdi_sqr:
// single_flit -> timing_variants -> back2back (50 flits) -> handshake.
// ---------------------------------------------------------------------------
class vseq_base extends uvm_sequence #(uvm_sequence_item);
    `uvm_object_utils(vseq_base)

    typedef sqr_pool #(uvm_sequencer_base) sqr_pool_type;

    uvm_sequencer_base rdi_sqr;
    uvm_sequencer_base ltsm_sqr;
    sqr_pool_type sqrs = sqr_pool_type::get_global_pool();
    // LTSM sequences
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
    //RDI sequences
    rdi_back2back_seq                               b2b_seq;
    rdi_handshake_seq                               handshake_seq;
    rdi_illegal_map_seq                             illegal_map_seq;
    rdi_single_flit_seq                             single_flit_seq;
    rdi_non_active_seq                              non_active_seq;
    rdi_timing_variants_seq                         timing_variants_seq;

    diff_scenarios ltsm_scenario = SCEN_1;
    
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
        mbtrain_linkspeed_to_phyretrain_seq       = ltsm_mbtrain_linkspeed_to_phyretrain_seq::type_id::create("mbtrain_linkspeed_to_phyretrain_seq");
        mbtrain_linkspeed_to_repair_seq           = ltsm_mbtrain_linkspeed_to_repair_seq::type_id::create("mbtrain_linkspeed_to_repair_seq");
        mbtrain_linkspeed_to_speedidle_seq        = ltsm_mbtrain_linkspeed_to_speedidle_seq::type_id::create("mbtrain_linkspeed_to_speedidle_seq");
        mbtrain_repair_seq                        = ltsm_mbtrain_repair_seq::type_id::create("mbtrain_repair_seq");
        phyretrain_seq                            = ltsm_phyretrain_seq::type_id::create("phyretrain_seq");
        l1_seq                                    = ltsm_l1_seq::type_id::create("l1_seq");
        trainerror_seq                            = ltsm_trainerror_seq::type_id::create("trainerror_seq");
    endtask

    task init_rdi_sequences();
        b2b_seq                                   = rdi_back2back_seq::type_id::create("b2b_seq");
        handshake_seq                             = rdi_handshake_seq::type_id::create("handshake_seq");
        illegal_map_seq                           = rdi_illegal_map_seq::type_id::create("illegal_map_seq");
        single_flit_seq                           = rdi_single_flit_seq::type_id::create("single_flit_seq");
        non_active_seq                            = rdi_non_active_seq::type_id::create("non_active_seq");
        timing_variants_seq                       = rdi_timing_variants_seq::type_id::create("timing_variants_seq");
    endtask
    
    function void set_scenario(diff_scenarios scenario);
        ltsm_scenario = scenario;
    endfunction

    // Override this in derived virtual sequences for scenario-specific steps
    virtual task run_middle(diff_scenarios scenario);
        case (scenario)
            SCEN_1: begin
                // Default flow: no loop before MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
            end
            SCEN_2: begin
                // MBTRAIN.LINKSPEED -> MBTRAIN.REPAIR -> MBTRAIN.TXSELFCAL loop
                mbtrain_linkspeed_to_repair_seq.start(ltsm_sqr);
                mbtrain_repair_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
            end
            SCEN_3: begin
                // MBTRAIN.LINKSPEED -> MBTRAIN.SPEEDIDLE loop (Speed Degradation)
                mbtrain_linkspeed_to_speedidle_seq.start(ltsm_sqr);
                mbtrain_speedidle_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
            end
            SCEN_4: begin
                // MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.SPEEDIDLE loop
                mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
                phyretrain_seq.start(ltsm_sqr);
                mbtrain_speedidle_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
            end
            SCEN_5: begin
                // MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.TXSELFCAL loop
                mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
                phyretrain_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
            end
            SCEN_6: begin
                // MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.REPAIR -> MBTRAIN.TXSELFCAL loop
                mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
                phyretrain_seq.start(ltsm_sqr);
                mbtrain_repair_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
            end
            SCEN_7: begin
                // MBTRAIN.LINKSPEED -> PHYRETRAIN -> L1 -> MBTRAIN.SPEEDIDLE loop
                mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
                phyretrain_seq.start(ltsm_sqr);
                l1_seq.start(ltsm_sqr);
                mbtrain_speedidle_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
            end
            default: begin
                // Default flow: no loop before MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
            end
        endcase
    endtask
    
    // Override this in derived virtual sequences for scenario-specific steps in active
    virtual task run_active();
        if (!single_flit_seq.randomize())
            `uvm_fatal(get_type_name(), "single_flit_seq randomize failed")
        single_flit_seq.start(rdi_sqr);

        if (!timing_variants_seq.randomize())
            `uvm_fatal(get_type_name(), "timing_variants_seq randomize failed")
        timing_variants_seq.start(rdi_sqr);

        if (!b2b_seq.randomize() with { num_flits == 50; })
            `uvm_fatal(get_type_name(), "b2b_seq randomize failed")
        b2b_seq.start(rdi_sqr);

        if (!handshake_seq.randomize())
            `uvm_fatal(get_type_name(), "handshake_seq randomize failed")
        handshake_seq.start(rdi_sqr);
    endtask

    task body();
    `uvm_info(get_type_name(), $sformatf("Running scenario: %0s", ltsm_scenario.name()), UVM_MEDIUM)

    set_sqr_handles();
    init_ltsm_common_sequences();
    init_rdi_sequences();

    reset_seq.start(ltsm_sqr);

    sbinit_mbinit_seq.start(ltsm_sqr);
    if (ltsm_base_sequence::train_error) begin
        trainerror_seq.start(ltsm_sqr);
        return;
    end

    mbtrain_valvref_datavref_seq.start(ltsm_sqr);
    mbtrain_speedidle_seq.start(ltsm_sqr);

    mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
    if (ltsm_base_sequence::train_error) begin
        trainerror_seq.start(ltsm_sqr);
        return;
    end

    run_middle(ltsm_scenario);
    if (ltsm_base_sequence::train_error) begin
        trainerror_seq.start(ltsm_sqr);
        return;
    end

    mbtrain_linkspeed_to_linkinit_seq.start(ltsm_sqr);
    active_seq.start(ltsm_sqr);
    run_active();
endtask
endclass
