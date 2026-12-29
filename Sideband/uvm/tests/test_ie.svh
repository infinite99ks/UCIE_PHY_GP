class test_ie extends test_base;
    `uvm_component_utils(test_ie)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_seq(string label, sb_base_vseq seq);
        `uvm_info("TEST_IE", $sformatf("Starting %s:", label), UVM_LOW)
        seq.start(e.vseqr);
    endtask

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);

        run_seq("IE_01", ie_01_vseq::type_id::create("ie_01"));
        run_seq("IE_02", ie_02_vseq::type_id::create("ie_02"));
        
        // IE_03 Case (a): Outgoing FIFOs full || Normal incoming
        e.tx_agt.drv.done_mode = DONE_ALWAYS_ACK;
        e.rx_agt.drv.done_mode = DONE_ALWAYS_ACK;
        run_seq("IE_03_A", ie_03_case_a_vseq::type_id::create("ie_03_a"));

        // IE_03 Case (b): Incoming FIFOs full/overflow || Normal outgoing
        run_seq("IE_03_B_BRINGUP", sb_bringup_vseq::type_id::create("ie_03_b_bringup"));
        e.tx_agt.drv.done_mode = DONE_WITHHOLD;
        e.rx_agt.drv.done_mode = DONE_WITHHOLD;
        run_seq("IE_03_B", ie_03_case_b_vseq::type_id::create("ie_03_b"));
        e.tx_agt.drv.done_mode = DONE_ALWAYS_ACK;
        e.rx_agt.drv.done_mode = DONE_ALWAYS_ACK;
        run_seq("IE_03_B_DRAIN", ie_drain_vseq::type_id::create("ie_03_b_drain"));

        run_seq("IE_04", ie_04_vseq::type_id::create("ie_04"));

        phase.drop_objection(this);
    endtask
endclass

//----------------------------------------------------------------------
// IE_05: Independent clocks in both directions (reuses ie_02_vseq).
// Run 10 times:
//   8 phase slices: +UVM_TESTNAME=test_ie_05 +PHASE_PS=<0|156|312|468|625|781|937|1093> +PPM=0
//   2 freq offsets: +UVM_TESTNAME=test_ie_05 +PHASE_PS=0 +PPM=<1000|-1000>
//----------------------------------------------------------------------
class test_ie_05 extends test_base;
    `uvm_component_utils(test_ie_05)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        ie_02_vseq seq = ie_02_vseq::type_id::create("ie_05");
        int unsigned ps = 0;
        int ppm_val = 0;

        void'($value$plusargs("PHASE_PS=%d", ps));
        void'($value$plusargs("PPM=%d", ppm_val));
        seq.phase_ps = ps;
        seq.ppm = ppm_val;
        // Pace outgoing bursts below u_tx_ser_fifo overflow (avoids frozen-RTL BUG #5)
        // so IE_05 isolates independent-clock (phase_ps / +/-1000 ppm) verification.
        seq.out_min_delay = 20;
        seq.out_max_delay = 25;

        phase.raise_objection(this);
        `uvm_info("TEST_IE_05",
                  $sformatf("Starting IE_05 (phase_ps=%0d, ppm=%0d)", ps, ppm_val),
                  UVM_LOW)
        seq.start(e.vseqr);
        e.ie_cov.sample_ie05(ps, ppm_val);
        phase.drop_objection(this);
    endtask
endclass