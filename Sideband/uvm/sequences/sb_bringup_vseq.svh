class sb_bringup_vseq extends sb_base_vseq;
  `uvm_object_utils(sb_bringup_vseq)

  function new(string name = "sb_bringup_vseq");
    super.new(name);
  endfunction

  task body();
    super.body();

    send_ltsm(ltsm_seq_item::RESET);
    send_ltsm(ltsm_seq_item::SET_INIT_START, 1);

    send_pattern();

    send_ltsm(ltsm_seq_item::WAIT_READY, 0, 1000);
    send_ltsm(ltsm_seq_item::SET_INIT_START, 0);

  endtask


  task send_ltsm(ltsm_seq_item::ltsm_operation_e operation,bit init_start = 0,int unsigned timeout_cycles = 1000);

    ltsm_seq_item tr;
    tr = ltsm_seq_item::type_id::create("tr");

    start_item(tr, -1, ltsm_sqr);

    tr.operation    = operation;
    tr.init_start   = init_start;
    tr.reset_cycles = 3;
    tr.timeout_cycles = timeout_cycles;

    finish_item(tr);

  endtask


  task send_pattern();

    phylink_seq_item tr;

    repeat (2) begin
      tr = phylink_seq_item::type_id::create("tr");

      start_item(tr, -1, phylink_sqr);

      tr.kind = raw;
      tr.gap_msg = 32;

      for (int i = 0; i < 64; i++)
        tr.raw_bits.push_back(i % 2 == 0);

      finish_item(tr);
    end

  endtask

endclass