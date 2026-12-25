// A template for the tests.

class test1 extends test_base;
  `uvm_component_utils(test1)

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    // tr_sequence seq;
    // seq = tr_sequence::type_id::create("seq");
    sb_bringup_vseq seq;
    seq = sb_bringup_vseq::type_id::create("seq");
    //----------------------------------------
    phase.raise_objection(this);
    `uvm_info("test1", "about to do seq.start", UVM_FULL)
    // seq.start(e.agnt.sqr);

    // Check the RTL transition to EXTRA_ITERS if the sequence gets stuck waiting for o_sb_ready.
    // i_clk may miss ui_counter == 95.
    seq.start(e.vseqr);
    repeat (2) @(e.agnt.vif.cb1);
    phase.drop_objection(this);
  endtask
endclass
