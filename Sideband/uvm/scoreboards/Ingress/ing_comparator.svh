class ing_comparator extends uvm_component; 
  `uvm_component_utils(ing_comparator) 
  
  delivered_msg exp_tr, act_tr; 
  int unsigned match_cnt, err_cnt;

  uvm_analysis_export   #(delivered_msg) exp_ap;
  uvm_analysis_export   #(delivered_msg) act_ap;

  uvm_tlm_analysis_fifo #(delivered_msg) exp_fifo;
  uvm_tlm_analysis_fifo #(delivered_msg) act_fifo;
  
  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    exp_ap  = new("exp_ap", this);
    act_ap  = new("act_ap", this); 
    exp_fifo = new("exp_fifo", this);
    act_fifo = new("act_fifo", this);
  endfunction

  function void connect_phase(uvm_phase phase); 
    super.connect_phase(phase);
    exp_ap.connect(exp_fifo.analysis_export); 
    act_ap.connect(act_fifo.analysis_export); 
  endfunction 
  
    function void flush();
    exp_fifo.flush();
    act_fifo.flush();
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      act_fifo.get(act_tr);
      if (!exp_fifo.try_get(exp_tr)) begin
        err_cnt++;
        `uvm_error("ING_SBD: Extra packet Mismatch:", act_tr.convert2string())
        continue;
      end
      if (exp_tr.is_req === act_tr.is_req && exp_tr.is_rsp === act_tr.is_rsp &&
          exp_tr.decoding === act_tr.decoding && exp_tr.info === act_tr.info &&
          exp_tr.data === act_tr.data && exp_tr.valid === act_tr.valid) begin
        match_cnt++;
        `uvm_info("ING_SBD: Match!", get_vector_str(), UVM_HIGH)
      end else begin
        err_cnt++;
        `uvm_error("ING_SBD: Mismatch:", get_vector_str())
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    int unsigned exp_rem = exp_fifo.used();
    int unsigned act_rem = act_fifo.used();
    super.report_phase(phase);

    if (exp_rem != 0 || act_rem != 0) begin
      `uvm_error(get_full_name(),
        $sformatf("Leftover transactions in FIFOs! Expected remaining: %0d (missing/dropped), Actual remaining: %0d (extra/phantom)",
                  exp_rem, act_rem))
    end

    if (err_cnt == 0 && exp_rem == 0 && act_rem == 0) begin
      `uvm_info(get_full_name(),
        $sformatf("PASSED - Matches: %0d | Errors: %0d", match_cnt, err_cnt), UVM_LOW)
    end
    else begin
      `uvm_error(get_full_name(),
        $sformatf("FAILED - Matches: %0d | Errors: %0d | Exp remaining: %0d | Act remaining: %0d",
                  match_cnt, err_cnt, exp_rem, act_rem))
    end
  endfunction

  function string get_vector_str();
    return($sformatf("Expected:%s  Actual:%s",
                exp_tr.convert2string(), act_tr.convert2string()));
  endfunction

endclass 
