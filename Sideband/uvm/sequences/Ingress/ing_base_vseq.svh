class ing_base_vseq extends sb_base_vseq;
    `uvm_object_utils(ing_base_vseq)

    function new(string name = "ing_base_vseq");
        super.new(name);
    endfunction

    function phylink_seq_item make_msg(int unsigned idx);
        phylink_seq_item itm = phylink_seq_item::type_id::create("itm");

        if (!itm.randomize() with {  {msgcode, subcode, opcode} == CAT_KEY[local::idx]; 
                                (info & ~CAT_INFO_MASK[local::idx]) == 0; 
                                (data & ~CAT_DATA_MASK[local::idx]) == 0;}) begin
            `uvm_fatal(get_full_name(), "RANDOMIZING FAILED")
        end
        return itm;
    endfunction

    task send(phylink_seq_item itm);
        start_item(itm, -1, phylink_sqr);
        finish_item(itm);
    endtask

    task send_raw(bit bits[$], int unsigned gap_msg = 32, int unsigned phase_ps = 0, int ppm = 0);
        phylink_seq_item itm = phylink_seq_item::type_id::create("itm");
        itm.kind = raw;
        itm.raw_bits = bits;
        itm.gap_msg = gap_msg;
        itm.phase_ps = phase_ps;
        itm.ppm = ppm;
        send(itm);
    endtask

    task send_idle(int unsigned gap_ui, int unsigned phase_ps = 0, int ppm = 0);
    phylink_seq_item itm = phylink_seq_item::type_id::create("itm");
        itm.kind = raw;
        itm.gap_msg = gap_ui;
        itm.phase_ps = phase_ps;
        itm.ppm = ppm;
        send(itm);
    endtask
endclass