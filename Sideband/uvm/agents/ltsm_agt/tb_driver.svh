
class tb_driver extends uvm_driver #(ltsm_seq_item);
  `uvm_component_utils(tb_driver)

  virtual ltsm_bfm vif;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    ltsm_seq_item tr;
    forever begin
      seq_item_port.get_next_item(tr);
      `uvm_info("LTSM_DRIVER", tr.convert2string(), UVM_FULL)
      drive_item(tr);
      seq_item_port.item_done();
    end
  endtask

  virtual task drive_item (ltsm_seq_item tr); 

    bit timed_out;

    case (tr.operation)

      ltsm_seq_item::RESET:
        vif.assert_reset(tr.reset_cycles);

      ltsm_seq_item::SET_INIT_START:
        vif.set_init_start(tr.init_start);

      ltsm_seq_item::PULSE_TIMER:
        vif.pulse_timer();

      ltsm_seq_item::WAIT_READY: begin
      vif.wait_ready(timed_out, tr.timeout_cycles);
      if (timed_out)
      `uvm_error("LTSM_DRIVER",$sformatf("wait_ready() timed out after %0d i_clk cycles",tr.timeout_cycles))
      end

       ltsm_seq_item::WAIT_CYCLES:
        vif.wait_cycles(tr.wait_cycles);

      default:
        `uvm_error("LTSM_DRIVER", "Invalid operation")
    endcase
    
  endtask
  
endclass
