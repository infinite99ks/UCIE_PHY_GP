class rdi_back2back_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_back2back_seq)
  rand int num_flits;

  function new(string name = "rdi_back2back_seq");
    super.new(name);
  endfunction
  task body();
    repeat (num_flits) begin
      if (!tr.randomize()) `uvm_error(get_type_name(), "error in randomization rdi_back2back_seq")
      send_flit();
    end
  endtask
endclass
