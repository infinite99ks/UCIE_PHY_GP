class sbinit_cover extends uvm_component;
    `uvm_component_utils(sbinit_cover)

    int sbi_train_scen;
    int sbi5_case;
    bit df1_switched, df1_out_ok, df1_in_ok;
    bit sbi6_sent, sbi6_rcvd, sbi6_timeout;
    bit sbi7_resp_rcvd, sbi7_resp_sent, sbi7_mbinit_exit;

    // SBI_1..4, SBI_10, DF_10: 11 training/fault/reset scenarios (test_sbinit)
    covergroup cg_sbi_training;
        cp_scen: coverpoint sbi_train_scen {
            bins sbi_1_10 = {0};
            bins sbi_2_valid = {1};
            bins sbi_2_127 = {2};
            bins sbi_2_all0 = {3};
            bins sbi_2_all1 = {4};
            bins sbi_2_rep128 = {5};
            bins sbi_2_dead_code = {6};
            bins sbi_3_extra = {7};
            bins sbi_4_timer = {8};
            bins df10_rst_cycling = {9};
            bins df10_rst_extra = {10};
        }
    endgroup

    // SBI_5: 3 TX-idle / first-msg cases (test_sbinit + test_sbinit_msg)
    covergroup cg_sbi5;
        cp_case: coverpoint sbi5_case {
            bins tx_idle_reset = {0};
            bins tx_idle_done  = {1};
            bins msg_mode_rx   = {2};
        }
    endgroup

    // DF_1: mode switch + outgoing msg + incoming msg = 3 bins
    covergroup cg_df1;
        cp_switched: coverpoint df1_switched { bins hit = {1}; }
        cp_out_ok:   coverpoint df1_out_ok { bins hit = {1}; }
        cp_in_ok:    coverpoint df1_in_ok  { bins hit = {1}; }
    endgroup

    // SBI_6: Out-of-Reset sent, received, timeout stop = 3 bins
    covergroup cg_sbi6;
        cp_sent:    coverpoint sbi6_sent { bins hit = {1}; }
        cp_rcvd:    coverpoint sbi6_rcvd { bins hit = {1}; }
        cp_timeout: coverpoint sbi6_timeout { bins hit = {1}; }
    endgroup

    // SBI_7: Done resp received, resp sent, MBINIT exit = 3 bins
    covergroup cg_sbi7;
        cp_resp_rcvd:   coverpoint sbi7_resp_rcvd { bins hit = {1}; }
        cp_resp_sent:   coverpoint sbi7_resp_sent { bins hit = {1}; }
        cp_mbinit_exit: coverpoint sbi7_mbinit_exit { bins hit = {1}; }
    endgroup

    function new(string name = "sbinit_cover", uvm_component parent = null);
        super.new(name, parent);
        cg_sbi_training = new();
        cg_sbi5 = new();
        cg_df1  = new();
        cg_sbi6 = new();
        cg_sbi7 = new();
    endfunction

    function void sample_train(int scen);
        sbi_train_scen = scen;
        cg_sbi_training.sample();
    endfunction

    function void sample_sbi5(int c);
        sbi5_case = c;
        cg_sbi5.sample();
    endfunction

    function void sample_df1(bit sw, bit out_ok, bit in_ok);
        df1_switched = sw;
        df1_out_ok = out_ok;
        df1_in_ok = in_ok;
        cg_df1.sample();
    endfunction

    function void sample_sbi6(bit sent, bit rcvd, bit timeout);
        sbi6_sent = sent;
        sbi6_rcvd = rcvd;
        sbi6_timeout = timeout;
        cg_sbi6.sample();
    endfunction

    function void sample_sbi7(bit resp_rcvd, bit resp_sent, bit mbinit_exit);
        sbi7_resp_rcvd = resp_rcvd;
        sbi7_resp_sent = resp_sent;
        sbi7_mbinit_exit = mbinit_exit;
        cg_sbi7.sample();
    endfunction
endclass