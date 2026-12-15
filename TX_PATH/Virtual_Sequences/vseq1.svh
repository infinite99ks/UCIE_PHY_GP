class vseq1 extends vseq_base;
    `uvm_object_utils(vseq1)

    function new(string name = "vseq1");
        super.new(name);
    endfunction //new()

    task body();
         // Create the sequences here
        // a_seq  a = a_seq::type_id::create("a");
        // b_seq  b = b_seq::type_id::create("b");
        ////////////////////////////
        ltsm_reset_seq                                  reset_seq;
        ltsm_sbinit_mbinit_seq                          sbinit_mbinit_seq;
        ltsm_mbtrain_valvref_datavref_seq               mbtrain_valvref_datavref_seq;
        ltsm_mbtrain_speedidle_seq                      mbtrain_speedidle_seq;
        ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq  mbtrain_txselfcal_to_datatrainCenter2_seq;
        ltsm_mbtrain_linkspeed_to_linkinit_seq          mbtrain_linkspeed_to_linkinit_seq ;
        ltsm_active_seq                                 active_seq;
     
        reset_seq                                         = ltsm_reset_seq::type_id::create("reset_seq");
        sbinit_mbinit_seq                                 = ltsm_sbinit_mbinit_seq::type_id::create("sbinit_mbinit_seq");
        mbtrain_valvref_datavref_seq                      = ltsm_mbtrain_valvref_datavref_seq::type_id::create("mbtrain_valvref_datavref_seq");
        mbtrain_speedidle_seq                             = ltsm_mbtrain_speedidle_seq::type_id::create("mbtrain_speedidle_seq");
        mbtrain_mbtrain_txselfcal_to_datatrainCenter2_seq = ltsm_mbtrain_mbtrain_txselfcal_to_datatrainCenter2_seq::type_id::create("mbtrain_mbtrain_txselfcal_to_datatrainCenter2_seq");
        mbtrain_linkspeed_to_linkinit_seq                 = ltsm_mbtrain_linkspeed_to_linkinit_seq::type_id::create("mbtrain_linkspeed_to_linkinit_seq");
        mbtrain_active_seq                                = ltsm_mbtrain_active_seq::type_id::create("mbtrain_active_seq");

        set_sqr_handles();

        reset_seq.start(ltsm_sqr);
        sbinit_mbinit_seq.start(ltsm_sqr);
        mbtrain_valvref_datavref_seq.start(ltsm_sqr);
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
        mbtrain_linkspeed_to_linkinit_seq.start(ltsm_sqr);
        mbtrain_active_seq.start(ltsm_sqr);
       

        // Start sequences here
        // Example
        
        // a.start(A1); 
        // fork 
        //     b.start(B); 
        //     a2.start(A2); 
        // join 
        // a.start(A1); 
    endtask
endclass //vseq1 extends vseq_base