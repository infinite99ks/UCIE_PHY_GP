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
        ltsm_reset_seq                  reset_seq;
        ltsm_sbinit_mbinit_seq          sbinit_mbinit_seq;
        ltsm_mbinit_repairmb_seq        mbinit_repairmb_seq;
        ltsm_mbtrain_val_data_vref_seq  mbtrain_val_data_vref_seq;
        ltsm_mbtrain_cal_seq            mbtrain_cal_seq;
        ltsm_mbtrain_val_data_train_seq mbtrain_val_data_train_seq;
        ltsm_mbtrain_linkspeed_seq      mbtrain_linkspeed_seq;
        ltsm_mbtrain_repair_seq         mbtrain_repair_seq;
        
        reset_seq                  = ltsm_reset_seq::type_id::create("reset_seq");
        sbinit_mbinit_seq          = ltsm_sbinit_mbinit_seq::type_id::create("sbinit_mbinit_seq");
        mbinit_repairmb_seq        = ltsm_mbinit_repairmb_seq::type_id::create("mbinit_repairmb_seq");
        mbtrain_val_data_vref_seq  = ltsm_mbtrain_val_data_vref_seq::type_id::create("mbtrain_val_data_vref_seq");
        mbtrain_cal_seq            = ltsm_mbtrain_cal_seq::type_id::create("mbtrain_cal_seq");
        mbtrain_val_data_train_seq = ltsm_mbtrain_val_data_train_seq::type_id::create("mbtrain_val_data_train_seq");
        mbtrain_linkspeed_seq      = ltsm_mbtrain_linkspeed_seq::type_id::create("mbtrain_linkspeed_seq");
        mbtrain_repair_seq         = ltsm_mbtrain_repair_seq::type_id::create("mbtrain_repair_seq");

        set_sqr_handles();

        if (!reset_seq.randomize()) `uvm_fatal("test1", "Failed to randomize RESET sequence")
        `uvm_info("test1", "Running RESET sequence", UVM_MEDIUM)
        reset_seq.start(ltsm_sqr);


        if (!sbinit_mbinit_seq.randomize() with {map_code == DEGRADE_TO_0_7_LANES;})
            `uvm_fatal("test1", "Failed to randomize SBINIT/MBINIT sequence")
        `uvm_info("test1", "Running SBINIT through MBINIT.REVERSAL", UVM_MEDIUM)
        sbinit_mbinit_seq.start(ltsm_sqr);


        if (!mbinit_repairmb_seq.randomize() with {map_code == DEGRADE_TO_0_7_LANES;})
            `uvm_fatal("test1", "Failed to randomize MBINIT.REPAIRMB sequence")
         `uvm_info("test1", "Running MBINIT.REPAIRMB", UVM_MEDIUM)
        mbinit_repairmb_seq.start(ltsm_sqr);


        if (!mbtrain_val_data_vref_seq.randomize() with { map_code == DEGRADE_TO_0_7_LANES; num_sweeps == 1;})
            `uvm_fatal("test1", "Failed to randomize MBTRAIN VREF sequence")
        `uvm_info("test1", "Running MBTRAIN.VALVREF through SPEEDIDLE", UVM_MEDIUM)
        mbtrain_val_data_vref_seq.start(ltsm_sqr);

        
        if (!mbtrain_cal_seq.randomize()) `uvm_fatal("test1", "Failed to randomize MBTRAIN calibration sequence")
        `uvm_info("test1", "Running MBTRAIN.TXSELFCAL and RXCLKCAL", UVM_MEDIUM)
        mbtrain_cal_seq.start(ltsm_sqr);


        if (!mbtrain_val_data_train_seq.randomize() with {num_sweeps == 1;})
            `uvm_fatal("test1", "Failed to randomize MBTRAIN data-training sequence")
        `uvm_info("test1", "Running MBTRAIN training substates", UVM_MEDIUM)
        mbtrain_val_data_train_seq.start(ltsm_sqr);


        if (!mbtrain_linkspeed_seq.randomize() with { map_code == DEGRADE_TO_0_7_LANES; exit_sel == LINKSPEED_EXIT_REPAIR;})
            `uvm_fatal("test1", "Failed to randomize MBTRAIN.LINKSPEED sequence")
        `uvm_info("test1", "Running MBTRAIN.LINKSPEED", UVM_MEDIUM)
        mbtrain_linkspeed_seq.start(ltsm_sqr);


        if (!mbtrain_repair_seq.randomize() with { map_code == DEGRADE_TO_0_7_LANES; exit_to_txselfcal == 1'b1;})
            `uvm_fatal("test1", "Failed to randomize MBTRAIN.REPAIR sequence")
         `uvm_info("test1", "Running MBTRAIN.REPAIR", UVM_MEDIUM)
        mbtrain_repair_seq.start(ltsm_sqr);
       
        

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