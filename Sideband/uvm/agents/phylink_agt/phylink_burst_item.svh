class phylink_burst_item extends uvm_sequence_item;
  `uvm_object_utils(phylink_burst_item)

  bit [63:0]   words[$];
  bit          has_gap;
  int unsigned gap_duration;
  int unsigned edge_count;
  realtime     start_time;
  realtime     end_time;
  bit          pattern_flag; // 1 = SBINIT pattern mode, 0 = message mode
  int counter;

  function new(string name = "phylink_burst_item");
    super.new(name);
    words.push_back({64{1'b0}});
  endfunction

  function void do_copy(uvm_object rhs);
    phylink_burst_item tr;
    if (!$cast(tr, rhs)) `uvm_fatal("PHYLINK_BURST", "Illegal do_copy() cast")
    super.do_copy(rhs);
    words        = tr.words;
    has_gap      = tr.has_gap;
    gap_duration = tr.gap_duration;
    edge_count   = tr.edge_count;
    start_time   = tr.start_time;
    end_time     = tr.end_time;
    pattern_flag = tr.pattern_flag;
  endfunction

  virtual function string convert2string();
    string s;
    s = "WORDS=[";
    foreach (words[i]) begin
        if (i > 0)
        s = {s, ", "};
        s = {s, $sformatf("0x%h", words[i])};
    end
    s = {s, $sformatf(
        "] | EDGES=%0d | HAS_GAP=%0b | GAP_DUR=%0d | T=[%0t -> %0t] | PAT=%0b",
        edge_count, has_gap, gap_duration, start_time, end_time, pattern_flag
    )};
    return s;
  endfunction

  function void unpack_bit(input bit serial_in, input realtime prev_edge, input realtime cur_ui);
    if(counter <= 63) begin
        words[$][counter] = serial_in;
        counter = counter + 1;
    end
    else begin
        words.push_back({{63{1'b0}}, serial_in});
        counter = 1;
    end

    if(edge_count == 0) begin
        start_time = $realtime;
        if(has_gap == 1'b1)
            gap_duration = ($realtime - prev_edge)/cur_ui - 1;
    end
    edge_count = edge_count + 1;
        
  endfunction
endclass