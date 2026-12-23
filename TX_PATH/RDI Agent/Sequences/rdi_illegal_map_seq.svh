class rdi_illegal_map_seq extends rdi_base_seq;
  `uvm_object_utils(rdi_illegal_map_seq)
  int num_flits;

  function new(string name = "rdi_illegal_map_seq");
    super.new(name);
  endfunction
  task body();
    tr.i_lp_irdy  = 1'b1;
    tr.i_lp_valid = 1'b1;
    bit [2:0] illegal_maps[3] = '{3'b000, 3'b110, 3'b111};
    int counter = 0;
    repeat (num_flits) begin
      lane_map = illegal_maps[counter%3];
      counter++;
      if (!tr.randomize(i_lp_data)) `uvm_fatal(get_type_name(), "failed to randomize data")
      drive_cycle();
    end

  endtask
endclass
