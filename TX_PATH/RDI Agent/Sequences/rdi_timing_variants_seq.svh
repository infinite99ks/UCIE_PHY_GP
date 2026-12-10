class rdi_timing_variants_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_timing_variants_seq)

  rand int unsigned num_flits;
  constraint c_num { soft num_flits inside {[20:50]}; }

  function new(string name = "rdi_timing_variants_seq");
    super.new(name);
  endfunction

  task body();
    int gap, delay, mode;

    repeat (num_flits) begin
      gap   = $urandom_range(0, 10); // random idle gap between flits
      delay = $urandom_range(1, 10); // 1..10 cycles skew between irdy & valid
      mode  = $urandom_range(0, 2);  // 0 = same cycle, 1 = irdy first, 2 = valid first

      if (gap > 0) send_idle(gap);

      if (!tr.randomize()) `uvm_fatal(get_type_name(), "Randomization failed")

      if (mode == 1) begin           // irdy before valid
        tr.i_lp_irdy = 1'b1; tr.i_lp_valid = 1'b0;
        repeat (delay) drive_cycle();
      end else if (mode == 2) begin  // valid before irdy
        tr.i_lp_irdy = 1'b0; tr.i_lp_valid = 1'b1;
        repeat (delay) drive_cycle();
      end

      send_flit(); // holds the SAME tr.i_lp_data with irdy=1, valid=1 until o_pl_trdy==1
    end

    send_idle(10); // let last flit drain cleanly
  endtask
endclass