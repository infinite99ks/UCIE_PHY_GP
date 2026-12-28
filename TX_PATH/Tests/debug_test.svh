class debug_test extends test_base;
    `uvm_component_utils(debug_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        ltsm_reset_seq            rst_seq;
        //ltsm_dummy_debug_seq dbg_seq; // <-- swap in any sequence to debug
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
        phase.raise_objection(this);
       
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

        // 1) Reset sequence first
        rst_seq = ltsm_reset_seq::type_id::create("rst_seq");
        rst_seq.start(e.agnt_ltsm.get_sequencer());

        // 2) Target sequence to debug
        //dbg_seq = ltsm_dummy_debug_seq::type_id::create("dbg_seq");
        sbinit_mbinit_seq.start(e.agnt_ltsm.get_sequencer());
        mbtrain_valvref_datavref_seq.start(e.agnt_ltsm.get_sequencer());
        mbtrain_speedidle_seq.start(e.agnt_ltsm.get_sequencer());
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(e.agnt_ltsm.get_sequencer());
        mbtrain_linkspeed_to_linkinit_seq.start(e.agnt_ltsm.get_sequencer());
        mbtrain_repair_seq.start(e.agnt_ltsm.get_sequencer());
         phyretrain_seq.start(e.agnt_ltsm.get_sequencer());
        l1_seq .start(e.agnt_ltsm.get_sequencer());
        trainerror_seq.start(e.agnt_ltsm.get_sequencer());
        phase.drop_objection(this);
    endtask
endclass