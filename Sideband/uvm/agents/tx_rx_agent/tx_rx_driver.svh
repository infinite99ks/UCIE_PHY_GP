typedef enum {
  DONE_ALWAYS_ACK,
  DONE_ACK_AFTER_N,
  DONE_WITHHOLD
} done_mode_e;

class tx_rx_driver #(type VIF = virtual tx_bfm.driver_mp) extends uvm_driver #(tx_rx_item);
  `uvm_component_param_utils(tx_rx_driver #(VIF))

  VIF          vif;
  done_mode_e  done_mode  = DONE_ALWAYS_ACK;
  int unsigned done_delay = 0;

  function new(string name = "tx_rx_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    wait (vif.i_reset === 1'b0);
    @(posedge vif.i_clk);

    fork
      drive_outbound_loop();
      handle_done_loop();
    join
  endtask

  virtual task drive_outbound_loop();
    tx_rx_item tr;
    forever begin
      wait (vif.i_reset === 1'b0);
      `uvm_info("DRV_RUN", "... getting next item ...", UVM_FULL)
      seq_item_port.get_next_item(tr);

      fork
        begin : drive_txn
          drive_item(tr);
        end
        begin : reset_abort
          @(posedge vif.i_reset);
        end
      join_any
      disable fork;

      seq_item_port.item_done();
      `uvm_info("DRV_RUN", "... next item done ...", UVM_FULL)
    end
  endtask

  virtual task drive_item(tx_rx_item tr);
    `uvm_info("drive_item", tr.input2string(), UVM_FULL)
    vif.drive_req_rsp(tr.enc, tr.info, tr.data, tr.hold, tr.gap,
                      tr.req, tr.rsp);
  endtask

  virtual task handle_done_loop();
    forever begin
      if (vif.i_reset) begin
        vif.withhold_done(1'b0);
        wait (vif.i_reset === 1'b0);
        @(posedge vif.i_clk);
        continue;
      end

      case (done_mode)
        DONE_WITHHOLD: begin
          vif.withhold_done(1'b1);
          @(posedge vif.i_clk);
        end
        DONE_ACK_AFTER_N: begin
          vif.withhold_done(1'b0);
          vif.pulse_done(done_delay);
        end
        default: begin // DONE_ALWAYS_ACK
          vif.withhold_done(1'b0);
          vif.pulse_done(0);
        end
      endcase
    end
  endtask
endclass
