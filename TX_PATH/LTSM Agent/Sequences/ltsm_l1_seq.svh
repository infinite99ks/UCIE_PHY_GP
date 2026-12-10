class ltsm_l1_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_l1_seq)

  rand bit exit_to_speedidle;

  constraint default_l1_c {
    soft exit_to_speedidle == 1'b1;
  }

  function new(string name = "ltsm_l1_seq");
    super.new(name);
  endfunction


  task body();
    `uvm_info(get_type_name(),$sformatf("Running L1:  exit_to_speedidle=%0b", exit_to_speedidle), UVM_MEDIUM)

    send_enc(ENC_L1);
    if (exit_to_speedidle) begin
      send_enc(ENC_MBTRAIN_SPEEDIDLE);
    end
  endtask
endclass