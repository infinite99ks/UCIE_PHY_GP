class rdi_base_seq extends uvm_sequence #(rdi_seq_item);
  `uvm_object_utils(rdi_base_seq)

  rdi_seq_item tr;
  rdi_seq_item rsp;

  rand bit [2:0] lane_map;
  constraint c_lane_map {
    soft lane_map inside {3'b011, 3'b001, 3'b010, 3'b100, 3'b101};
  }

  function new(string name = "rdi_base_seq");
    super.new(name);
    tr = rdi_seq_item::type_id::create("tr");
  endfunction

  // 1. Drive 1 clock cycle using `tr` and capture DUT response into `rsp`
  virtual task drive_cycle();
    tr.i_lane_map_code = lane_map;
    start_item(tr);
    finish_item(tr);
    get_response(rsp);
  endtask

  // 2. Drive N idle cycles (irdy=0, valid=0, data=0)
  virtual task send_idle(int n_cycles);
    tr.i_lp_irdy  = 1'b0;
    tr.i_lp_valid = 1'b0;
    tr.i_lp_data  = '0;
    repeat (n_cycles) drive_cycle();
  endtask

  // 3. Hold `tr.i_lp_data` with irdy=1, valid=1 until o_pl_trdy == 1
  virtual task send_flit(int max_wait = 100);
    int cycles = 0;
    tr.i_lp_irdy  = 1'b1;
    tr.i_lp_valid = 1'b1;
    do begin
      drive_cycle();
      cycles++;
      if (cycles >= max_wait && rsp.o_pl_trdy !== 1'b1) begin
        `uvm_error(get_type_name(),
                   $sformatf("Timeout (%0d cycles) waiting for o_pl_trdy!", max_wait))
        break;
      end
    end while (rsp.o_pl_trdy !== 1'b1);
  endtask
endclass