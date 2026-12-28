`ifndef TEST_SBINIT_SVH
`define TEST_SBINIT_SVH

class test_sbinit extends test_base;
    `uvm_component_utils(test_sbinit)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_cmd(string label, sbinit_cmd_e q[$]);
        sbinit_vseq seq = sbinit_vseq::type_id::create(label);
        seq.cmd_q = q;
        `uvm_info("TEST_SBINIT", $sformatf("Starting %s:", label), UVM_LOW)
        seq.start(e.vseqr);
    endtask

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);

        // SBI_1 & SBI_10
        run_cmd("SBI_1_10", '{RESET, INIT_ON, WAIT_LONG});

        // SBI_2
        run_cmd("SBI_2_VALID",'{RESET, INIT_ON, SEND_PATTERN, WAIT_READY});
        run_cmd("SBI_2_127",'{RESET, INIT_ON, SEND_64, HOLD_32, SEND_63, HOLD_32, WAIT_LONG});
        run_cmd("SBI_2_ALL0",'{RESET, INIT_ON, SEND_ZEROS_128, WAIT_LONG});
        run_cmd("SBI_2_ALL1",'{RESET, INIT_ON, SEND_ONES_128,  WAIT_LONG});
        run_cmd("SBI_2_REP128",'{RESET, INIT_ON, SEND_64, HOLD_32, SEND_63_REP, HOLD_32, WAIT_LONG});
        run_cmd("SBI_2_DEAD_CODE",'{RESET, INIT_ON, SEND_PATTERN, WAIT_READY, INIT_OFF, SEND_64, HOLD_32, INIT_ON, WAIT_LONG, WAIT_MID});

        // SBI_3
        run_cmd("SBI_3",'{RESET, INIT_ON, SEND_PATTERN, WAIT_READY, WAIT_MID});

        //SBI_5 Case 1 (reset) & Case 2 (DONE idle)
        run_cmd("SBI_5",'{RESET, INIT_ON, SEND_PATTERN, WAIT_READY, WAIT_MID, INIT_OFF});

        // SBI_4
        run_cmd("SBI_4",'{RESET, INIT_ON, WAIT_LONG, PULSE_TIMER, WAIT_LONG, PULSE_TIMER, WAIT_LONG});

        // DF_10
        run_cmd("DF_10_CYCLING",'{RESET, INIT_ON, WAIT_SHORT, RESET, INIT_ON, SEND_PATTERN, WAIT_READY});

        run_cmd("DF_10_EXTRA",'{RESET, INIT_ON, SEND_PATTERN, WAIT_MID, RESET, INIT_ON, SEND_PATTERN, WAIT_READY});

        phase.drop_objection(this);
    endtask
endclass

`endif