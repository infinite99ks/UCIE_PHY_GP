class vseq_base extends uvm_sequence #(uvm_sequence_item);
    `uvm_object_utils(vseq_base)

    typedef sqr_pool #(uvm_sequencer_base) sqr_pool_type;

    uvm_sequencer_base rdi_sqr;
    uvm_sequencer_base ltsm_sqr;
    sqr_pool_type sqrs = sqr_pool_type::get_global_pool();

    ltsm_reset_seq                                  reset_seq;
    ltsm_sbinit_mbinit_seq                          sbinit_mbinit_seq;
    ltsm_mbtrain_valvref_datavref_seq               mbtrain_valvref_datavref_seq;
    ltsm_mbtrain_speedidle_seq                      mbtrain_speedidle_seq;
    ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq  mbtrain_txselfcal_to_datatrainCenter2_seq;
    ltsm_mbtrain_linkspeed_to_linkinit_seq          mbtrain_linkspeed_to_linkinit_seq ;
    
    function new(string name = "vseq_base");
        super.new(name);
    endfunction

    function void set_sqr_handles();
        rdi_sqr  = sqrs.get("rdi_sqr");
        ltsm_sqr = sqrs.get("ltsm_sqr");
    endfunction

    task init_ltsm_common_sequences();
        reset_seq                                 = ltsm_reset_seq::type_id::create("reset_seq");
        sbinit_mbinit_seq                         = ltsm_sbinit_mbinit_seq::type_id::create("sbinit_mbinit_seq");
        mbtrain_valvref_datavref_seq              = ltsm_mbtrain_valvref_datavref_seq::type_id::create("mbtrain_valvref_datavref_seq");
        mbtrain_speedidle_seq                     = ltsm_mbtrain_speedidle_seq::type_id::create("mbtrain_speedidle_seq");
        mbtrain_txselfcal_to_datatrainCenter2_seq = ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq::type_id::create("mbtrain_txselfcal_to_datatrainCenter2_seq");
        mbtrain_linkspeed_to_linkinit_seq         = ltsm_mbtrain_linkspeed_to_linkinit_seq::type_id::create("mbtrain_linkspeed_to_linkinit_seq");
    endtask
endclass
