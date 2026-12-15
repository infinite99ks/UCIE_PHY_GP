// scenario 3: MBTRAIN.LINKSPEED -> PHYRETRAIN -> MBTRAIN.SPEEDIDLE Loop
// ---------------------------------------------------------------------------
// RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
// -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2
// MBTRAIN.LINKSPEED -> PHYRETRAIN -> re-enters (MBTRAIN.SPEEDIDLE)
// -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
class vseq3 extends vseq_base;
    `uvm_object_utils(vseq3)

    function new(string name = "vseq3");
        super.new(name);
    endfunction 

    virtual task run_middle();
        mbtrain_linkspeed_to_phyretrain_seq = ltsm_mbtrain_linkspeed_to_phyretrain_seq::type_id::create("mbtrain_linkspeed_to_phyretrain_seq");
        phyretrain_seq                      = ltsm_phyretrain_seq::type_id::create("phyretrain_seq");
        mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
        phyretrain_seq.start(ltsm_sqr);
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
    endtask
endclass 