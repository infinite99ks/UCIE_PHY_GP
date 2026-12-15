// scenario 2: MBTRAIN.LINKSPEED -> MBTRAIN.REPAIR -> MBTRAIN.TXSELFCAL loop
// ---------------------------------------------------------------------------
// RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
// -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2 
// MBTRAIN.LINKSPEED -> MBTRAIN.REPAIR -> re-enters MBTRAIN.TXSELFCAL
// -> MBTRAIN.RXCLKCAL -> MBTRAIN.VALTRAINCENTER -> MBTRAIN.VALTRAINVREF
// -> MBTRAIN.DATATRAINCENTER1 -> MBTRAIN.DATATRAINVREF -> MBTRAIN.RXDESKEW
// -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
class vseq1 extends vseq_base;
    `uvm_object_utils(vseq1)

    function new(string name = "vseq1");
        super.new(name);
    endfunction 

    virtual task run_middle();
        mbtrain_linkspeed_to_repair_seq = ltsm_mbtrain_linkspeed_to_repair_seq::type_id::create("mbtrain_linkspeed_to_repair_seq");
        mbtrain_repair_seq              = ltsm_mbtrain_repair_seq::type_id::create("mbtrain_repair_seq");

        mbtrain_linkspeed_to_repair_seq.start(ltsm_sqr);
        mbtrain_repair_seq.start(ltsm_sqr);
        //re-enter to mbtrain.txselfcal
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
    endtask
endclass 