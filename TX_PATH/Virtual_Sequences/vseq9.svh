


class vseq9 extends vseq_base;
    `uvm_object_utils(vseq9)

    function new(string name = "vseq9");
        super.new(name);
    endfunction


    virtual task body();
        set_sqr_handles();
        init_ltsm_common_sequences();
        init_rdi_sequences();
        reset_seq.start(ltsm_sqr);

        // ltsm_illegal_map_seq driving the illegal lane_maps

        if(!illegal_map_seq.randomize())
            `uvm_fatal("illegal_map_seq","failed to randomize")

        illegal_map_seq.start(rdi_sqr);

    endtask

endclass    