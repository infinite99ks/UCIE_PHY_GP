`uvm_analysis_imp_decl(_clk_sent)

class ing_clk_cover extends uvm_component;
    `uvm_component_utils(ing_clk_cover)

    uvm_analysis_imp_clk_sent #(phylink_seq_item, ing_clk_cover) clk_sent_imp;

    int unsigned rx_phase_ps;
    int unsigned iclk_phase_ps = 625;
    int          rx_ppm;
    int unsigned drift_phase_ps;

    // ING_12: 8 rx_phase_ps slices + 8 I_CLK_PHASE_PS slices = 16 bins.
    covergroup cg_ing12_phase;
        cp_rx_phase: coverpoint rx_phase_ps {
            bins slice[8] = {[0:1249]};
        }
        cp_iclk_phase: coverpoint iclk_phase_ps {
            bins slice[8] = {[0:1249]};
        }
    endgroup

    //ING_13: 2 ppm directions (+faster/-slower) x 8 drift slices = 16 bins.
    covergroup cg_ing13_ppm;
        cp_dir: coverpoint rx_ppm {
            bins faster = {[1:$]};
            bins slower = {[$:-1]};
        }
        cp_drift: coverpoint drift_phase_ps {
            bins slice[8] = {[0:1249]};
        }
        cross cp_dir, cp_drift;
    endgroup

    function new(string name = "ing_clk_cover", uvm_component parent = null);
        super.new(name, parent);
        cg_ing12_phase = new();
        cg_ing13_ppm = new();
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        clk_sent_imp = new("clk_sent_imp", this);
        void'(uvm_config_db#(int unsigned)::get(this, "", "I_CLK_PHASE_PS", iclk_phase_ps));
    endfunction

    function void write_clk_sent(phylink_seq_item item);
        if (item.kind != packet) return;

        if (item.ppm == 0) begin
            rx_phase_ps = item.phase_ps % 1250;
            cg_ing12_phase.sample();
        end else begin
            rx_ppm = item.ppm;
            drift_phase_ps = int'(longint'($realtime / 1ps) % 1250);
            cg_ing13_ppm.sample();
        end
    endfunction
endclass