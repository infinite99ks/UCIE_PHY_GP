class egr_comparator extends uvm_component; 
  `uvm_component_utils(egr_comparator) 
  
  phylink_burst_item exp_tr, act_tr; 
  int unsigned match_cnt, err_cnt;
  bit wait_data = 1'b0;
  bit tx_turn = 1'b1;
  int rst_count = 0;

  uvm_analysis_export   #(phylink_burst_item) exp_tx_ap;
  uvm_analysis_export   #(phylink_burst_item) exp_rx_ap;
  uvm_analysis_export   #(phylink_burst_item) act_ap;

  uvm_tlm_analysis_fifo #(phylink_burst_item) exp_tx_fifo;
  uvm_tlm_analysis_fifo #(phylink_burst_item) exp_rx_fifo;  
  uvm_tlm_analysis_fifo #(phylink_burst_item) act_fifo;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    exp_tx_ap  = new("exp_tx_ap", this);
    exp_rx_ap  = new("exp_rx_ap", this);
    act_ap  = new("act_ap", this);
    exp_tx_fifo = new("exp_tx_fifo", this);
    exp_rx_fifo = new("exp_rx_fifo", this);
    act_fifo = new("act_fifo", this);
  endfunction

  function void connect_phase(uvm_phase phase); 
    super.connect_phase(phase);
    exp_tx_ap.connect(exp_tx_fifo.analysis_export);
    exp_rx_ap.connect(exp_rx_fifo.analysis_export); 
    act_ap.connect(act_fifo.analysis_export);
  endfunction 
  
  function void flush();
    exp_tx_fifo.flush();
    exp_rx_fifo.flush();
    act_fifo.flush();
    wait_data = 1'b0;
    tx_turn = 1'b1;
    rst_count = rst_count + 1;
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      int temp = rst_count;
      act_fifo.get(act_tr);
      if(temp != rst_count)
        continue;
      if(act_tr.pattern_flag === 1'b1) continue;
      if(act_tr.words.size() != 1 || act_tr.edge_count != 64) begin
        err_cnt++;
        `uvm_error("EGR_SBD: burst is not 64 bits, Mismatch: ", act_tr.convert2string())
        continue;
      end

      if(!wait_data) begin
        int idx = -1;
        logic[20:0] key = {act_tr.words[0][21:14], act_tr.words[0][39:32],
        act_tr.words[0][4:0]};
        for (int i = 0; i < CAT_N; i++) begin
          if(CAT_KEY[i] === key) begin
            idx = i;
            break;
            end
        end
        if(idx == -1) begin
          if(key === {8'h00, 8'h00, 5'b10101}) begin
            phylink_burst_item temp_tr;
            bit tx_has = exp_tx_fifo.try_peek(exp_tr);
            bit rx_has = exp_rx_fifo.try_peek(temp_tr);
            tx_has = tx_has && ({exp_tr.words[0][21:14], exp_tr.words[0][39:32],
                      exp_tr.words[0][4:0]} === {8'h00, 8'h00, 5'b10101});
            rx_has = rx_has && ({temp_tr.words[0][21:14], temp_tr.words[0][39:32],
                      temp_tr.words[0][4:0]} === {8'h00, 8'h00, 5'b10101});
            wait_data = 1'b0;
            if(tx_has && !rx_has) begin
              tx_turn = 1'b1;              
            end
            else if(!tx_has && rx_has) begin
              tx_turn = 1'b0;              
            end
            else if(!tx_has && !rx_has) begin
              err_cnt++;
              `uvm_error("EGR_SBD:Extra packet Mismatch:", act_tr.convert2string())
              continue;
            end
            else begin
              if(exp_tr.words == act_tr.words) begin
                void'(exp_tx_fifo.try_get(exp_tr));
                match_cnt++;
                `uvm_info("EGR_SBD: Match!",get_vector_str(), UVM_HIGH)
                continue;
              end
              else if(temp_tr.words == act_tr.words) begin
                void'(exp_rx_fifo.try_get(exp_tr));
                match_cnt++;
                `uvm_info("EGR_SBD: Match!",get_vector_str(), UVM_HIGH)
                continue;
              end
              else begin
                err_cnt++;
                `uvm_error("EGR_SBD: extra packet Mismatch:", act_tr.convert2string())
                continue;
              end
            end
          end
          else begin
            err_cnt++;
            `uvm_error("EGR_SBD: Unknown encoding Mismatch: ", act_tr.convert2string())
            continue;
          end
        end
        if(idx != -1) begin
          tx_turn = !CAT_DEST_TX[idx];
          wait_data = (act_tr.words[0][4:0] === 5'b11011);
        end
      end
      else
        wait_data = 1'b0;
      
      if(tx_turn) begin
        if(!exp_tx_fifo.try_get(exp_tr)) begin
          err_cnt++;
          `uvm_error("EGR_SBD:Extra tx packet Mismatch:", act_tr.convert2string())
          continue;
        end
      end
      else begin
        if(!exp_rx_fifo.try_get(exp_tr)) begin
          err_cnt++;
          `uvm_error("EGR_SBD:Extra rx packet Mismatch:", act_tr.convert2string())
          continue;
        end
      end
      if(act_tr.words == exp_tr.words)
      begin 
        match_cnt++;
        `uvm_info("EGR_SBD: Match!",get_vector_str(), UVM_HIGH)
      end
      else begin
        err_cnt++;
        `uvm_error("EGR_SBD: Mismatch:", get_vector_str())
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    int unsigned exp_tx_rem = exp_tx_fifo.used();
    int unsigned exp_rx_rem = exp_rx_fifo.used();
    int unsigned act_rem = act_fifo.used();
    super.report_phase(phase);

    if (exp_tx_rem != 0 || act_rem != 0 || exp_rx_rem != 0 || wait_data != 0) begin
      `uvm_error(get_full_name(),
        $sformatf("Leftover transactions in FIFOs! Expected tx remaining: %0d (missing/dropped), Expected rx remaining: %0d (missing/dropped), Actual remaining: %0d (extra/phantom), wait_data: %0b",
                  exp_tx_rem, exp_rx_rem, act_rem, wait_data))
    end

    if (err_cnt == 0 && exp_tx_rem == 0 && act_rem == 0 && exp_rx_rem == 0 && wait_data == 0) begin
      `uvm_info(get_full_name(),
        $sformatf("PASSED - Matches: %0d | Errors: %0d", match_cnt, err_cnt), UVM_LOW)
    end
    else begin
      `uvm_error(get_full_name(),
        $sformatf("FAILED - Matches: %0d | Errors: %0d | Exp tx remaining: %0d | Exp rx remaining: %0d | Act remaining: %0d | wait_data: %0b",
                  match_cnt, err_cnt, exp_tx_rem, exp_rx_rem, act_rem, wait_data))
    end
  endfunction

  function string get_vector_str();
    return($sformatf("Expected:%s  Actual:%s",
                exp_tr.convert2string(), act_tr.convert2string()));
  endfunction
endclass 
