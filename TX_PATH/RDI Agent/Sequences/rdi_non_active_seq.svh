class rdi_non_active_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_non_active_seq)
  
  bit run_until_stop = 1'b0;
  bit stop           = 1'b0;

  function new(string name = "rdi_non_active_seq");
    super.new(name);
  endfunction
  task body();
    tr.i_lp_irdy  = 1'b1;
    tr.i_lp_valid = 1'b1;
    if (run_until_stop) begin
      while (!stop) begin
        if (!tr.randomize(i_lp_data))
          `uvm_fatal(get_type_name(), "failed to randomize data in rdi non active sequence")
        drive_cycle();
      end
    end 
    send_idle(10);
  endtask
endclass
