class sb_bringup_vseq extends sb_base_vseq;
  `uvm_object_utils(sb_bringup_vseq)

  int unsigned phase_ps = 0;
  int ppm = 0;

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

  task send_pattern();

    phylink_seq_item tr;

    repeat (2) begin
      tr = phylink_seq_item::type_id::create("tr");

      start_item(tr, -1, phylink_sqr);

      tr.kind = raw;
      tr.gap_msg = 32;
      tr.phase_ps = phase_ps;
      tr.ppm      = ppm;

      for (int i = 0; i < 64; i++)
        tr.raw_bits.push_back(i % 2 == 0);

      finish_item(tr);
    end

  endtask

endclass