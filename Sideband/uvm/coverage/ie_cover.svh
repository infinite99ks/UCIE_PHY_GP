class ie_cover extends uvm_component;
    `uvm_component_utils(ie_cover)

    int ie01_pair, ie01_dir, ie01_win;
    int ie02_align;
    int ie03_case;
    int ie04_rst_pt;
    int unsigned ie05_phase_ps;
    int ie05_ppm;

    //IE_01: 3 pairs x 2 FSM dirs x 3 incoming windows = 18 bins
    covergroup cg_ie01;
        cp_pair: coverpoint ie01_pair {
            bins sbinit_done = {0};
            bins mbinit_param = {1};
            bins trainerror = {2};
        }
        cp_dir: coverpoint ie01_dir {
            bins tx_fsm = {0};
            bins rx_fsm = {1};
        }
        cp_win: coverpoint ie01_win {
            bins before_p = {0};
            bins during_p = {1};
            bins after_p = {2};
        }
        cross cp_pair, cp_dir, cp_win;
    endgroup

    //IE_02: 3 full-duplex start alignments = 3 bins
    covergroup cg_ie02;
        cp_align: coverpoint ie02_align {
            bins phy_before = {0};
            bins phy_together = {1};
            bins phy_after = {2};
        }
    endgroup

    //IE_03: 2 cross-direction back-pressure cases = 2 bins
    covergroup cg_ie03;
        cp_case: coverpoint ie03_case {
            bins case_a_out_full = {0};
            bins case_b_in_full = {1};
        }
    endgroup

    //IE_04: 5 mid-traffic reset points = 5 bins
    covergroup cg_ie04;
        cp_reset_pt: coverpoint ie04_rst_pt {
            bins out_hdr = {0};
            bins out_data = {1};
            bins in_hdr = {2};
            bins in_data = {3};
            bins pin_gap = {4};
        }
    endgroup

    //IE_05: 8 rx phase slices + 2 ppm directions = 10 bins
    covergroup cg_ie05_phase;
        cp_phase: coverpoint ie05_phase_ps {
            bins slice[8] = {[0:1249]};
        }
    endgroup

    covergroup cg_ie05_ppm;
        cp_ppm: coverpoint ie05_ppm {
            bins faster = {[1:$]};
            bins slower = {[$:-1]};
        }
    endgroup

    function new(string name = "ie_cover", uvm_component parent = null);
        super.new(name, parent);
        cg_ie01 = new();
        cg_ie02 = new();
        cg_ie03 = new();
        cg_ie04 = new();
        cg_ie05_phase = new();
        cg_ie05_ppm = new();
    endfunction

    function void sample_ie01(int pair, int dir, int win);
        ie01_pair = pair;
        ie01_dir = dir;
        ie01_win = win;
        cg_ie01.sample();
    endfunction

    function void sample_ie02(int align);
        ie02_align = align;
        cg_ie02.sample();
    endfunction

    function void sample_ie03(int c);
        ie03_case = c;
        cg_ie03.sample();
    endfunction

    function void sample_ie04(int rst_pt);
        ie04_rst_pt = rst_pt;
        cg_ie04.sample();
    endfunction

    function void sample_ie05(int unsigned ps, int ppm);
        if (ppm == 0) begin
            ie05_phase_ps = ps;
            cg_ie05_phase.sample();
        end else begin
            ie05_ppm = ppm;
            cg_ie05_ppm.sample();
        end
    endfunction
endclass