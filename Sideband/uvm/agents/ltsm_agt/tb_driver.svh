
class tb_driver extends uvm_driver #(ltsm_seq_item);
  `uvm_component_utils(tb_driver)

  virtual ltsm_bfm vif;

  function new (string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    ltsm_seq_item tr;
    // initialize();
    forever begin
      `uvm_info("DEBUG: Driver Run",  "... getting next item ...", UVM_FULL)
      seq_item_port.get_next_item(tr);
      drive_item(tr);
      seq_item_port.item_done();
      `uvm_info("DEBUG: Driver Run",     "... next item done ...", UVM_FULL)
    end
  endtask


  // virtual task initialize (); // @0 - Does not use clocking block
  //   `uvm_info("INIT", "Initialize (time @0)", UVM_HIGH)

  //   //// CODE TO BE EDITED ////
  //   vif.rst_n <= '0;
  //   vif.din   <= '1;  // Initialize din with 1's to verify that reset works
  //   @vif.cb1;         // @(posedge vif.clk);
  //   //// CODE TO BE EDITED ////

  // endtask

  virtual task drive_item (ltsm_seq_item tr);
    // `uvm_info("drive_item", tr.input2string(), UVM_FULL)
    // //// CODE TO BE EDITED ////
    // vif.cb1.rst_n <= tr.rst_n;
    // vif.cb1.din   <= tr.din;
    // //// CODE TO BE EDITED ////
    // @vif.cb1;         // @(posedge vif.clk); 

    case (tr.operation)

      ltsm_seq_item::RESET:
        vif.assert_reset(tr.reset_cycles);

      ltsm_seq_item::SET_INIT_START:
        vif.set_init_start(tr.init_start);

      ltsm_seq_item::PULSE_TIMER:
        vif.pulse_timer();

      ltsm_seq_item::WAIT_READY:
        vif.wait_ready();

      default:
        `uvm_error("LTSM_DRIVER", "Invalid operation")

    endcase
    
  endtask
endclass
