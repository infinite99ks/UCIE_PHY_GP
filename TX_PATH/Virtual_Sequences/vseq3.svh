//----- This virtual sequence will test scenario 3 (RESET ->MBINIT-> .....-> MBTRAIN,LINKSPPED -> MBTRAIN.SPEEDIDLE->....->ACTIVE)
class vseq2 extends vseq_base;
    `uvm_object_utils(vseq2)

    function new(string name = "vseq2");
        super.new(name);
    endfunction //new()

    task body();

        ltsm_mbtrain_linkspeed_to_speedidle_seq mbtrain_linkspeed_to_speedidle_seq ;
        ltsm_active_seq                      active_seq;
        active_seq                      = ltsm_active_seq::type_id::create("active_seq");
        mbtrain_linkspeed_to_speedidle_seq = ltsm_mbtrain_linkspeed_to_speedidle_seq::type_id::create("mbtrain_linkspeed_to_speedidle_seq");

        init_ltsm_common_sequences();
        set_sqr_handles();

        reset_seq.start(ltsm_sqr);
        sbinit_mbinit_seq.start(ltsm_sqr);
        mbtrain_valvref_datavref_seq.start(ltsm_sqr);
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
        mbtrain_linkspeed_to_speedidle_seq.start(ltsm_sqr);
        //re-enter to mbtrain.speedidle
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
        mbtrain_linkspeed_to_linkinit_seq.start(ltsm_sqr);
        active_seq.start(ltsm_sqr);
       
    endtask
endclass //vseq2 extends vseq_base