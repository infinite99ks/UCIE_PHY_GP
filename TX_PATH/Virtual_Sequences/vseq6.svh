// scenario 6: MBTRAIN.LINKSPEED -> PHYRETRAIN -> L1 -> MBTRAIN.SPEEDIDLE Loop
//--------------------------------------------------------------------------------------
// RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
// -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2
// ->  MBTRAIN.LINKSPEED -> PHYRETRAIN -> L1 -> re-enters (MBTRAIN.SPEEDIDLE)
// -> MBTRAIN.TXSELFCAL -> MBTRAIN.RXCLKCAL -> ... -> MBTRAIN.DATATRAINCENTER2
// -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
//--------------------------------------------------------------------------------------
class vseq6 extends vseq_base;
    `uvm_object_utils(vseq6)

    function new(string name = "vseq6");
        super.new(name);
    endfunction //new()

    virtual task run_middle();
        mbtrain_linkspeed_to_phyretrain_seq = ltsm_mbtrain_linkspeed_to_phyretrain_seq::type_id::create("mbtrain_linkspeed_to_phyretrain_seq");
        phyretrain_seq                      = ltsm_phyretrain_seq::type_id::create("phyretrain_seq");
        l1_seq                              = ltsm_l1_seq::type_id::create("l1_seq");
        mbtrain_linkspeed_to_phyretrain_seq.start(ltsm_sqr);
        phyretrain_seq.start(ltsm_sqr);
        l1_seq.start(ltsm_sqr);
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
    endtask
endclass 