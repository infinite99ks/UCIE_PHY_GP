`ifndef SB_ENV_SVH
`define SB_ENV_SVH

class sb_env extends uvm_env;
    `uvm_component_utils(sb_env)

    sb_virtual_sequencer vseqr;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        vseqr = sb_virtual_sequencer::type_id::create("vseqr", this);
    endfunction
endclass

`endif
