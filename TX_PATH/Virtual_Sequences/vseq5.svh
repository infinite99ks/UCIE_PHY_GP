// scenario 5: MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.REPAIR -> MBTRAIN.TXSELFCAL Loop
// --------------------------------------------------------------------------------------
// RESET -> SBINIT -> MBINIT -> ....-> MBTRAIN.LINKSPEED -> PHYRETRAIN -> re-enters MBTRAIN (at MBTRAIN.REPAIR)
// -> MBTRAIN.TXSELFCAL -> MBTRAIN.RXCLKCAL -> ...-> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// --------------------------------------------------------------------------------------
class vseq5 extends vseq_base;
    `uvm_object_utils(vseq5)

    function new(string name = "vseq5");
        super.new(name);
    endfunction 

    virtual task run_middle();
        mbtrain_linkspeed_to_phyretrain_seq = ltsm_mbtrain_linkspeed_to_phyretrain_seq::type_id::create("mbtrain_linkspeed_to_phyretrain_seq");
        phyretrain_seq                      = ltsm_phyretrain_seq::type_id::create("phyretrain_seq");
        mbtrain_repair_seq                  = ltsm_mbtrain_repair_seq::type_id::create("mbtrain_repair_seq");

        mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
        phyretrain_seq.start(ltsm_sqr);
        mbtrain_repair_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
    endtask
endclass 