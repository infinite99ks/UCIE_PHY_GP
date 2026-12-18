class phylink_monitor extends uvm_monitor;
  `uvm_component_utils(phylink_monitor)

  virtual phylink_bfm vif;

  uvm_analysis_port #(phylink_seq_item) input_ap;
  uvm_analysis_port #(phylink_seq_item) output_ap;
  uvm_analysis_port #(phylink_seq_item) done_ap;

  phylink_seq_item input_tr;
  phylink_seq_item output_tr;
  int input_counter = 0;
  int output_counter = 0;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    input_ap = new("input_ap", this);
    output_ap = new("output_ap", this);
    done_ap = new("done_ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    fork 
      sample_input();
      sample_output();
      message_done();
      watch_reset();
    join 
  endtask


  task sample_input();
    bit done;
    input_tr = phylink_seq_item::type_id::create("input_tr");
    forever begin
      @(vif.rx_cb);
      if(vif.rx_cb.i_rx_sb_clk === 1'b1 && vif.i_rx_sb_clk === 1'b0 && !vif.i_reset) begin
        input_tr.unpack_bit(vif.rx_cb.i_rx_sb_data, done, input_counter);
        `uvm_info("PHYLINK_MON_INPUT", input_tr.convert2string(), UVM_FULL)
        if(done) begin
            input_ap.write(input_tr);
            input_tr = phylink_seq_item::type_id::create("input_tr");
        end
        end
    end
  endtask

  task sample_output();
    bit done;
    output_tr = phylink_seq_item::type_id::create("output_tr");
    forever begin
      @(vif.tx_cb);
      if(vif.tx_cb.o_tx_sb_clk === 1'b1 && vif.o_tx_sb_clk === 1'b0 && !vif.i_reset) begin
        output_tr.unpack_bit(vif.tx_cb.o_tx_sb_data, done, output_counter);
        `uvm_info("PHYLINK_MON_OUTPUT", output_tr.convert2string(), UVM_FULL)
        if(done) begin
            output_ap.write(output_tr);
            output_tr = phylink_seq_item::type_id::create("output_tr");
        end
      end
    end
  endtask

  task message_done();
    phylink_seq_item tr;
    forever begin
      @(posedge vif.o_sb_cur_msg_done);
      if(vif.o_sb_cur_msg_done === 1'b1 && !vif.i_reset) begin
        tr = phylink_seq_item::type_id::create("tr");
        tr.o_sb_cur_msg_done = vif.o_sb_cur_msg_done;
        done_ap.write(tr);
        `uvm_info("PHYLINK_MON_DONE", tr.convert2string(), UVM_FULL)
      end
    end
  endtask

  task watch_reset();
    forever begin 
      @(posedge vif.i_reset);
      if(input_counter != 0) begin
        input_tr = phylink_seq_item::type_id::create("input_tr");
        input_counter = 0;
      end
      if(output_counter != 0) begin
        output_tr = phylink_seq_item::type_id::create("output_tr");
        output_counter = 0;
      end
    end
  endtask
endclass
