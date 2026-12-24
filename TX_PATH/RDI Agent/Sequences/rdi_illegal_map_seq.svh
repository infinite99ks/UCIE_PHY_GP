class rdi_illegal_map_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_illegal_map_seq)
  rand int unsigned num_flits;
  constraint flits{
    num_flits inside {[3:10]};
  }
  function new(string name = "rdi_illegal_map_seq");
    super.new(name);
  endfunction
  task body();
    send_idle(1); // to fix 1 cycle lag between ltsm monitor and rdi monitor
    tr.i_lp_irdy  = 1'b1;
    tr.i_lp_valid = 1'b1;
    repeat (num_flits) begin
      if (!tr.randomize(i_lp_data)) `uvm_fatal(get_type_name(), "failed to randomize data")
      drive_cycle();
    end
    send_idle(10);
  endtask
endclass
