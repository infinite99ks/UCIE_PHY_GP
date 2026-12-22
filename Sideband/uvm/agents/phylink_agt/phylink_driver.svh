class phylink_driver extends uvm_driver #(phylink_seq_item);
  `uvm_component_utils(phylink_driver)
  uvm_analysis_port #(phylink_seq_item) sent_ap;
  virtual phylink_bfm vif;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sent_ap = new("sent_ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    phylink_seq_item tr;
    phylink_seq_item tr_copy;
    @(posedge vif.i_clk); // To settle an edge before reset.
    
    forever begin
      wait(vif.i_reset === 'b0);
      seq_item_port.get_next_item(tr);
      tr_copy = phylink_seq_item::type_id::create("tr_copy");
      tr_copy.copy(tr);
      sent_ap.write(tr_copy);
      `uvm_info("DRV_RUN", tr.convert2string, UVM_FULL)
      drive_item(tr);
      seq_item_port.item_done();
    end
  endtask

  task drive_item (phylink_seq_item tr);
    bit bits[]; // Raw or data.
    bit bits_hdr[]; // For header.
    if(tr.kind == raw) begin
      bits = tr.raw_bits;
      vif.drive_bits(bits, tr.phase_ps, tr.ppm);
    end
    else begin
      tr.hdr_pack(bits_hdr);
      vif.drive_bits(bits_hdr, tr.phase_ps, tr.ppm);
      if(tr.has_data) begin
        vif.idle(tr.gap_hd);
        tr.data_pack(bits);
        vif.drive_bits(bits, tr.phase_ps, tr.ppm);
      end
    end
    vif.idle(tr.gap_msg);
  endtask

endclass
