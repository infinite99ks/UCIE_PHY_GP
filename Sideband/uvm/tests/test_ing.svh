// Small helper class.
class ing_setup_vseq extends ing_base_vseq;
    `uvm_object_utils(ing_setup_vseq)

    function new(string name = "ing_setup_vseq");
        super.new(name);
    endfunction

    task body();
        super.body();
        send_ltsm(ltsm_seq_item::RESET);
        send_ltsm(ltsm_seq_item::SET_INIT_START, 1'b0);
    endtask
endclass

class test_ing extends test_base;
    `uvm_component_utils(test_ing)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_seq(string label, ing_base_vseq seq);
        `uvm_info("TEST_ING", $sformatf("Starting %s:", label), UVM_LOW)
        seq.start(e.vseqr);
    endtask

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        // Setup: reset + message mode (i_sb_init_start = 0)
        run_seq("SETUP", ing_setup_vseq::type_id::create("setup"));

        // Legal traffic
        run_seq("ING_01", ing_01_vseq::type_id::create("ing_01"));
        run_seq("ING_02", ing_02_vseq::type_id::create("ing_02"));
        run_seq("ING_03", ing_03_vseq::type_id::create("ing_03"));
        run_seq("ING_04", ing_04_vseq::type_id::create("ing_04"));
        run_seq("ING_05", ing_05_vseq::type_id::create("ing_05"));

        // Data integrity & parity
        run_seq("ING_10", ing_10_vseq::type_id::create("ing_10"));
        run_seq("ING_16", ing_16_vseq::type_id::create("ing_16"));
        run_seq("ING_14", ing_14_vseq::type_id::create("ing_14"));
        run_seq("ING_15", ing_15_vseq::type_id::create("ing_15"));
        run_seq("ING_21", ing_21_vseq::type_id::create("ing_21"));

        // Filtering & negative
        run_seq("ING_17", ing_17_vseq::type_id::create("ing_17"));
        run_seq("ING_18", ing_18_vseq::type_id::create("ing_18"));
        run_seq("ING_19", ing_19_vseq::type_id::create("ing_19"));
        run_seq("ING_20", ing_20_vseq::type_id::create("ing_20"));

        // Raw / RTL-behavior
        run_seq("ING_06", ing_06_vseq::type_id::create("ing_06"));
        run_seq("ING_07", ing_07_vseq::type_id::create("ing_07"));
        run_seq("ING_08", ing_08_vseq::type_id::create("ing_08"));
        run_seq("ING_09", ing_09_vseq::type_id::create("ing_09"));
        run_seq("ING_11", ing_11_vseq::type_id::create("ing_11"));
        phase.drop_objection(this);
    endtask
endclass