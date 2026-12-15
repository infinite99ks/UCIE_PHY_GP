// scenario 2: MBTRAIN.LINKSPEED -> MBTRAIN.SPEEDIDLE Loop (Speed Degradation loop)
// ---------------------------------------------------------------------------
// RESET -> SBINIT -> MBINIT -> MBTRAIN.VALVREF -> MBTRAIN.DATAVREF
// -> MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL -> ... -> MBTRAIN.DATATRAINCENTER2
// -> MBTRAIN.LINKSPEED -> re-enters MBTRAIN.SPEEDIDLE -> MBTRAIN.TXSELFCAL
// -> ... -> MBTRAIN.DATATRAINCENTER2 -> MBTRAIN.LINKSPEED -> LINKINIT -> ACTIVE
// ---------------------------------------------------------------------------
class vseq2 extends vseq_base;
    `uvm_object_utils(vseq2)

    function new(string name = "vseq2");
        super.new(name);
    endfunction 

    virtual task run_middle();
        mbtrain_linkspeed_to_speedidle_seq = ltsm_mbtrain_linkspeed_to_speedidle_seq::type_id::create("mbtrain_linkspeed_to_speedidle_seq");
        mbtrain_linkspeed_to_speedidle_seq.start(ltsm_sqr);
        //re-enter to mbtrain.speedidle
        mbtrain_speedidle_seq.start(ltsm_sqr);
        mbtrain_txselfcal_to_datatrainCenter2_seq.start(ltsm_sqr);
    endtask
endclass 