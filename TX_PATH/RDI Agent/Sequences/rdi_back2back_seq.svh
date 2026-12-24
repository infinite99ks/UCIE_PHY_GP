class rdi_back2back_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_back2back_seq)
  rand int unsigned num_flits;
  constraint flits{
    soft num_flits inside {[50:100]};
  }

  function new(string name = "rdi_back2back_seq");
    super.new(name);
  endfunction
  task body();
    repeat (num_flits) begin
      if (!tr.randomize()) `uvm_error(get_type_name(), "error in randomization rdi_back2back_seq")
      send_flit();
    end
    send_idle(10);
  endtask
endclass
