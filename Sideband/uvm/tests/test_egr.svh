// Small helper class.
class egr_setup_vseq extends egr_base_vseq;
    `uvm_object_utils(egr_setup_vseq)

    function new(string name = "egr_setup_vseq");
        super.new(name);
    endfunction

    task body();
        super.body();
        send_ltsm(ltsm_seq_item::RESET);
        send_ltsm(ltsm_seq_item::SET_INIT_START, 1'b0);
    endtask
endclass

class test_egr extends test_base;
    `uvm_component_utils(test_egr)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_seq(string label, ing_base_vseq seq);
        `uvm_info("TEST_EGR", $sformatf("Starting %s:", label), UVM_LOW)
        seq.start(e.vseqr);
    endtask

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        // Setup: reset + message mode (i_sb_init_start = 0)
        run_seq("SETUP", egr_setup_vseq::type_id::create("setup"));

        run_seq("EGR_01", egr_01_vseq::type_id::create("egr_01"));
        run_seq("EGR_02", egr_02_vseq::type_id::create("egr_02"));
        run_seq("EGR_03", egr_03_vseq::type_id::create("egr_03"));
        run_seq("EGR_04", egr_04_vseq::type_id::create("egr_04"));
        /*run_seq("EGR_05", egr_05_vseq::type_id::create("egr_05"));
        run_seq("EGR_06", egr_10_vseq::type_id::create("egr_06"));
        run_seq("EGR_07", egr_16_vseq::type_id::create("egr_07"));
        run_seq("EGR_08", egr_14_vseq::type_id::create("egr_08"));
        run_seq("EGR_09", egr_15_vseq::type_id::create("egr_09"));
        run_seq("EGR_10", egr_21_vseq::type_id::create("egr_10"));
        run_seq("EGR_11", egr_17_vseq::type_id::create("egr_11"));
        run_seq("EGR_12", egr_18_vseq::type_id::create("egr_12"));*/
        phase.drop_objection(this);
    endtask
endclass