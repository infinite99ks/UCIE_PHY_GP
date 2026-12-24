// scenario 8: TX-IO-02 non-ACTIVE stress across all 34 non_active[] LTSM states
// ---------------------------------------------------------------------------
// Runs rdi_non_active_seq (i_lp_irdy=1, i_lp_valid=1, random i_lp_data) in
// parallel with LTSM across RESET, SBINIT, MBINIT, MBTRAIN (including REPAIR,
// PHYRETRAIN, L1), LINKINIT, TRAINERROR, and back to RESET.
// ---------------------------------------------------------------------------
class vseq8 extends vseq_base;
    `uvm_object_utils(vseq8)

    function new(string name = "vseq8");
        super.new(name);
    endfunction

    virtual task body(); //can override it because it inherts virtual from uvm_sequence
        set_sqr_handles();
        init_ltsm_common_sequences();
        init_rdi_sequences();

        mbtrain_linkspeed_to_repair_seq     = ltsm_mbtrain_linkspeed_to_repair_seq::type_id::create("mbtrain_linkspeed_to_repair_seq");
        mbtrain_repair_seq                  = ltsm_mbtrain_repair_seq::type_id::create("mbtrain_repair_seq");
        mbtrain_linkspeed_to_phyretrain_seq = ltsm_mbtrain_linkspeed_to_phyretrain_seq::type_id::create("mbtrain_linkspeed_to_phyretrain_seq");
        phyretrain_seq                      = ltsm_phyretrain_seq::type_id::create("phyretrain_seq");
        l1_seq                              = ltsm_l1_seq::type_id::create("l1_seq");
        trainerror_seq                      = ltsm_trainerror_seq::type_id::create("trainerror_seq");

        non_active_seq.run_until_stop = 1'b1;
        non_active_seq.stop           = 1'b0;

        fork
            begin
                reset_seq.start(ltsm_sqr);
                sbinit_mbinit_seq.start(ltsm_sqr);
                mbtrain_valvref_datavref_seq.start(ltsm_sqr);
                mbtrain_speedidle_seq.start(ltsm_sqr);
                mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
                mbtrain_linkspeed_to_repair_seq.start(ltsm_sqr);
                mbtrain_repair_seq.start(ltsm_sqr);
                mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
                phyretrain_seq.start(ltsm_sqr);
                l1_seq.start(ltsm_sqr);
                mbtrain_speedidle_seq.start(ltsm_sqr);
                mbtrain_linkspeed_to_linkinit_seq.start(ltsm_sqr);
                trainerror_seq.start(ltsm_sqr);
                reset_seq.start(ltsm_sqr);
                non_active_seq.stop = 1'b1;
            end
            begin
                non_active_seq.start(rdi_sqr);
            end
        join
    endtask
endclass
