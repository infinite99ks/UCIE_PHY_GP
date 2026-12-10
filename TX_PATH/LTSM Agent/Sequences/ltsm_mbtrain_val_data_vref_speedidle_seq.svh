// UCIe Module optimizes Vref on its Valid Receiver by adjusting Receiver reference voltage and 
// performing one or more Receiver-initiated Data-to-Clock point tests 
class ltsm_mbtrain_val_data_vref_seq extends uvm_sequence #(ltsm_seq_item);
  `uvm_object_utils(ltsm_mbtrain_val_data_vref_seq)

  rand int unsigned       num_sweeps; // number of Vref point tests to perform (1-4)
  rand ltsm_map_encodings_e map_code;

  function new(string name = "ltsm_mbtrain_datavref_seq");
    super.new(name);
  endfunction

  task send_enc(ltsm_encodings_e enc);
    ltsm_seq_item tr;
    ltsm_seq_item rsp;
    bit tx_flag=0;
    `uvm_info(get_type_name(),$sformatf("Starting %s seq: ",enc.name()), UVM_MEDIUM)
    tr = ltsm_seq_item::type_id::create("tr");
   
    while (!tx_flag)begin
    start_item(tr);
    if (!tr.randomize() with {
      tr.i_tx_encoding   == enc;
      tr.i_lane_map_code == map_code;
    }) begin
      `uvm_fatal(get_type_name(),
        $sformatf("Randomization failed for encoding %0s", enc.name()))
    end
    `uvm_info(get_type_name(), tr.input2string(), UVM_HIGH)
    finish_item(tr);
    get_response(rsp);if (rsp != null && (rsp.o_tx_done === 1'b1)) begin
        tx_flag = 1'b1;
      end
    end
  endtask

  task body();
    ltsm_encodings_e enc_q[$] = {ENC_MBTRAIN_VALVREF,ENC_MBTRAIN_DATAVREF};
    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      send_enc(target_enc);
      repeat (num_sweeps) begin
        send_enc(ENC_RX_EYE_LFSR_CLEAR);
        send_enc(ENC_RX_EYE_PAT_GEN);
      end
    end

    send_enc(ENC_MBTRAIN_SPEEDIDLE);
  endtask
endclass