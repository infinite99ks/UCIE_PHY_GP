class rdi_single_flit_seq extends rdi_base_seq;

  `uvm_object_utils(rdi_single_flit_seq)

  rand int unsigned pre_idle_cycles,post_idle_cycles;

  constraint idle_cycles{
    soft pre_idle_cycles inside{[50:200]};
    soft post_idle_cycles inside{[50:200]};
  }

  function new (string name = "rdi_single_flit_seq");
    super.new(name);
  endfunction

    task body;
        `uvm_info("body", "about to do do_item", UVM_FULL)
        send_idle(pre_idle_cycles);
        if (!tr.randomize()) `uvm_fatal(get_type_name(), "Randomization failed")
        send_flit();
        send_idle(post_idle_cycles);  
  endtask

endclass
