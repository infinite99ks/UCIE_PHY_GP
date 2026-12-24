// scenario 7: Normal ACTIVE RDI traffic flow (TX-IO-01, 03..12, 14, 16; TX-PATH42..46)
// ---------------------------------------------------------------------------
// Uses vseq_base default bring-up (RESET -> ... -> LINKINIT -> ACTIVE), then
// overrides run_active() to run progressive RDI traffic on rdi_sqr:
// single_flit -> timing_variants -> back2back (50 flits) -> handshake.
// ---------------------------------------------------------------------------
class vseq7 extends vseq_base;
    `uvm_object_utils(vseq7)

    function new(string name = "vseq7");
        super.new(name);
    endfunction 

    virtual task run_active();
    if (!single_flit_seq.randomize())
        `uvm_fatal(get_type_name(), "single_flit_seq randomize failed")
    single_flit_seq.start(rdi_sqr);

    if (!timing_variants_seq.randomize())
        `uvm_fatal(get_type_name(), "timing_variants_seq randomize failed")
    timing_variants_seq.start(rdi_sqr);

    if (!b2b_seq.randomize() with { num_flits == 50; })
        `uvm_fatal(get_type_name(), "b2b_seq randomize failed")
    b2b_seq.start(rdi_sqr);

    if (!handshake_seq.randomize())
        `uvm_fatal(get_type_name(), "handshake_seq randomize failed")
    handshake_seq.start(rdi_sqr);
endtask

endclass 