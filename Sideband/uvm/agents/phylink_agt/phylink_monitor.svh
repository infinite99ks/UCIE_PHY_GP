class phylink_monitor extends uvm_monitor;
  `uvm_component_utils(phylink_monitor)

  virtual phylink_bfm vif;

  uvm_analysis_port #(phylink_burst_item) input_ap;
  uvm_analysis_port #(phylink_burst_item) output_ap;

  phylink_burst_item input_tr;
  phylink_burst_item output_tr;

  localparam realtime NOMINAL_UI = 1.25ns;
  localparam realtime GAP_TIMEOUT = 1.5 * NOMINAL_UI;
  realtime prev_input_edge;
  realtime prev_output_edge;
  realtime cur_input_ui = NOMINAL_UI;
  realtime cur_output_ui = NOMINAL_UI;
  bit reset_input = 1'b0;
  bit reset_output = 1'b0;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    input_ap = new("input_ap", this);
    output_ap = new("output_ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    fork 
      sample_input();
      sample_output();
    join    
  endtask

  task sample_input();
    input_tr = phylink_burst_item::type_id::create("input_tr");
    forever begin
      if(input_tr.edge_count > 0) begin
        fork
          capture_input();
          input_timeout();
          watch_input_reset();
        join_any
      end
      else begin
        fork
          capture_input();
          watch_input_reset();
        join_any
      end
      disable fork;
      if(reset_input === 1'b1 || vif.i_reset !== 1'b0) begin
        reset_input = 1'b0;
        input_tr = phylink_burst_item::type_id::create("input_tr");
        cur_input_ui = NOMINAL_UI;
      end
    end 
  endtask

  task capture_input();
      forever begin
        @(vif.rx_cb);
        if(vif.rx_cb.i_rx_sb_clk === 1'b1 && vif.i_rx_sb_clk === 1'b0 && !vif.i_reset) begin
          if(input_tr.edge_count == 0)
            input_tr.pattern_flag = vif.i_sb_init_start;
          else if(input_tr.edge_count > 0)
            cur_input_ui = $realtime - prev_input_edge;
          input_tr.unpack_bit(vif.rx_cb.i_rx_sb_data, prev_input_edge, cur_input_ui);
          `uvm_info("PHYLINK_MON_INPUT", input_tr.convert2string(), UVM_FULL)
          prev_input_edge = $realtime;
          break;
        end
      end
  endtask

  task input_timeout();
    #(GAP_TIMEOUT);
    input_tr.end_time = prev_input_edge;
    input_ap.write(input_tr);
    input_tr = phylink_burst_item::type_id::create("input_tr");
    input_tr.has_gap = 1'b1;
  endtask

  task watch_input_reset();
    @(posedge vif.i_reset);
    reset_input = 1'b1;
  endtask 

  task sample_output();
    output_tr = phylink_burst_item::type_id::create("output_tr");
    forever begin
      if(output_tr.edge_count > 0) begin
        fork
          capture_output();
          output_timeout();
          watch_output_reset();
        join_any
      end
      else begin
        fork
          capture_output();
          watch_output_reset();
        join_any
      end
      disable fork;
      if(reset_output === 1'b1 || vif.i_reset !== 1'b0) begin
        reset_output = 1'b0;
        output_tr = phylink_burst_item::type_id::create("output_tr");
        cur_output_ui = NOMINAL_UI;
      end
    end 
  endtask

  task capture_output();
      forever begin
      @(vif.tx_cb);
      if(vif.tx_cb.o_tx_sb_clk === 1'b1 && vif.o_tx_sb_clk === 1'b0 && !vif.i_reset) begin
        if(output_tr.edge_count == 0)
          output_tr.pattern_flag = vif.i_sb_init_start;
        else if(output_tr.edge_count > 0)
          cur_output_ui = $realtime - prev_output_edge;
        output_tr.unpack_bit(vif.tx_cb.o_tx_sb_data, prev_output_edge, cur_output_ui);
        `uvm_info("PHYLINK_MON_OUTPUT", output_tr.convert2string(), UVM_FULL)
        prev_output_edge = $realtime;
        break;
      end
      end
  endtask  

  task output_timeout();
    #(GAP_TIMEOUT);
    output_tr.end_time = prev_output_edge;
    output_ap.write(output_tr);
    output_tr = phylink_burst_item::type_id::create("output_tr");
    output_tr.has_gap = 1'b1;
  endtask

  task watch_output_reset();
    @(posedge vif.i_reset);
    reset_output = 1'b1;
  endtask 
endclass

  
