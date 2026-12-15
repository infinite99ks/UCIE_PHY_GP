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
        ltsm_active_seq  active_seq;
        active_seq  = ltsm_active_seq::type_id::create("active_seq");
        init_ltsm_common_sequences();
        set_sqr_handles();

        reset_seq.start(ltsm_sqr);
        sbinit_mbinit_seq.start(ltsm_sqr);
        mbtrain_valvref_datavref_seq.start(ltsm_sqr);
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
        mbtrain_linkspeed_to_linkinit_seq.start(ltsm_sqr);
        active_seq.start(ltsm_sqr);
       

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