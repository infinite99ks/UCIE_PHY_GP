class test_ing_12 extends test_base;
    `uvm_component_utils(test_ing_12)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        ing_clk_vseq seq = ing_clk_vseq::type_id::create("ing_12");
        void'($value$plusargs("PHASE_PS=%d", seq.phase_ps));

        phase.raise_objection(this);
        `uvm_info("TEST_ING_12", $sformatf("Starting ING_12 (phase_ps=%0d):", seq.phase_ps), UVM_LOW)
        seq.start(e.vseqr);
        phase.drop_objection(this);
    endtask
endclass

class test_ing_13 extends test_base;
    `uvm_component_utils(test_ing_13)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        ing_clk_vseq seq = ing_clk_vseq::type_id::create("ing_13");
        void'($value$plusargs("PPM=%d", seq.ppm));

        phase.raise_objection(this);
        `uvm_info("TEST_ING_13", $sformatf("Starting ING_13 (ppm=%0d):", seq.ppm), UVM_LOW)
        seq.start(e.vseqr);
        phase.drop_objection(this);
    endtask
endclass