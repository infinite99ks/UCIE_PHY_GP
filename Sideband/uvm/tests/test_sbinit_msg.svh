class test_sbinit_msg extends test_base;
    `uvm_component_utils(test_sbinit_msg)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_seq(string label, sb_base_vseq seq);
        `uvm_info("TEST_SBINIT_MSG", $sformatf("Starting %s:", label), UVM_LOW)
        seq.start(e.vseqr);
    endtask

    task run_phase(uvm_phase phase);
        sbi6_out_of_reset_vseq sbi6_to;
        phase.raise_objection(this);

        run_seq("SBI_5_MSG", sbi5_msg_vseq::type_id::create("sbi5_msg"));
        e.sbinit_cov.sample_sbi5(2);
        
        run_seq("DF_1", df1_mode_switch_vseq::type_id::create("df1"));
        e.sbinit_cov.sample_df1(1, 1, 1);
        
        run_seq("SBI_6_NORMAL", sbi6_out_of_reset_vseq::type_id::create("sbi6_normal"));
        e.sbinit_cov.sample_sbi6(1, 1, 0);
        sbi6_to = sbi6_out_of_reset_vseq::type_id::create("sbi6_timeout");
        sbi6_to.timeout_mode = 1'b1;
        run_seq("SBI_6_TIMEOUT", sbi6_to);
        e.sbinit_cov.sample_sbi6(1, 0, 1);

        run_seq("SBI_7", sbi7_done_exchange_vseq::type_id::create("sbi7"));
        e.sbinit_cov.sample_sbi7(1, 1, 1);

        phase.drop_objection(this);
    endtask
endclass