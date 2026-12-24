class rdi_non_active_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_non_active_seq)
  
  rand int unsigned num_cycles;
  constraint cycles{
    soft num_cycles inside {[10:50]};
  }

  function new(string name = "rdi_non_active_seq");
    super.new(name);
  endfunction
  task body();
    tr.i_lp_irdy  = 1'b1;
    tr.i_lp_valid = 1'b1;
    repeat (num_cycles) begin
      if (!tr.randomize(i_lp_data))
        `uvm_fatal(get_type_name(), "failed to randomize data in rdi non active sequence")
      drive_cycle();
    end
  endtask
endclass
