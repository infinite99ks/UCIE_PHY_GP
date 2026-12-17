typedef enum logic [1:0] {
  TO_DTC1 = 2'b00,
  TO_DTC2 = 2'b01,
  TO_TRAINERROR = 2'b10
} exit_from_rxdeskew;

class ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq extends ltsm_base_sequence;
  `uvm_object_utils(ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq)

   rand exit_from_rxdeskew exit_state;
   static int unsigned max_itr=0;
   constraint exit_c {
      exit_state dist{
        TO_DTC2:=70,
        TO_DTC1:=20,
        TO_TRAINERROR:=10
      };
   }
  function new (string name = "ltsm_mbtrain_txselfcal_to_datatrainCenter2_seq");
    super.new(name);
  endfunction

 task body();
     //rand exit_from_rxdeskew exit_state;
     bit error_flag;
     bit parent_rx_deskew_op;
    ltsm_encodings_e enc_q[$] = {
    //-----MBTRAIN.TXSELFCAL-----
      ENC_MBTRAIN_TXSELFCAL,
      ENC_TXSELFCAL_END_HND,
    //-----MBTRAIN.RXCLKCAL-----
      ENC_MBTRAIN_RXCLKCAL,
      ENC_RXCLKCAL_CLK_SHIFT_OP,  
      ENC_RXCLKCAL_END_HND,
    //-----MBTRAIN.VALTRAINCENTER-----
      ENC_MBTRAIN_VALTRAINCENTER,
      ENC_VALTRAINCENTER_END_HND,
    //-----MBTRAIN.VALTRAINVREF-----
      ENC_MBTRAIN_VALTRAINVREF,
      ENC_VALTRAINVREF_END_HND ,
    //-----MBTRAIN.DATATRAINCENTER1------
      ENC_MBTRAIN_DTC1,
      ENC_DTC1_END_HND,
    //-----MBTRAIN.DATATRAINVREF-----
      ENC_MBTRAIN_DATATRAINVREF,
      ENC_DATATRAINVREF_END_HND ,
    //-----MBTRAIN.RXDESKEW-----
      ENC_MBTRAIN_RXDESKEW,
      ENC_RXDESKEW_EQ_PRESET_HND,
      ENC_RXDESKEW_DESKEW_OP,
      ENC_RXDESKEW_END_HND,
    //-----MBTRAIN.DATATRAINCENTER2
      ENC_MBTRAIN_DTC2,
      ENC_DTC2_END_HND};
    `uvm_info(get_type_name(), "Running MBTRAIN.TXSELFCAL sequence to MBTRAIN.DATATRAINCENTER2 sequences", UVM_MEDIUM)

    while (enc_q.size() > 0) begin
      ltsm_encodings_e target_enc = enc_q.pop_front();
      
      `uvm_info(get_type_name(),
        $sformatf("Running target encoding: %0s", target_enc.name()), UVM_MEDIUM)
      send_enc(target_enc);

      if(target_enc == ENC_MBTRAIN_VALTRAINCENTER||target_enc == ENC_MBTRAIN_DTC1 ||target_enc == ENC_MBTRAIN_DTC2 ) begin
        rand_sweeps ();
          ltsm_encodings_e tx_pt_q[$] = tx_point_tests_q;
            while(tx_pt_q.size() > 0) begin
                ltsm_encodings_e curr_enc=tx_pt_q.pop_front();
                send_enc(curr_enc);
                if (curr_enc==ENC_D2C_TX_RESULT_HND) begin
                 repeat (num_sweeps-1) begin 
                  send_enc(ENC_TX_EYE_LFSR_CLEAR); 
                  send_enc(ENC_TX_EYE_PAT_GEN);
                  send_enc(ENC_D2C_TX_RESULT_HND);
                  end
                end
            end
      end
      else if (target_enc == ENC_MBTRAIN_VALTRAINVREF||target_enc == ENC_MBTRAIN_DATATRAINVREF||target_enc == ENC_RXDESKEW_DESKEW_OP) begin
        parent_rx_deskew_op = target_enc == ENC_RXDESKEW_DESKEW_OP? 1:0;
        rand_sweeps ();
        repeat (num_sweeps) begin
          ltsm_encodings_e rx_pt_q[$] = rx_point_tests_q;
                while(rx_pt_q.size() > 0) begin
                 ltsm_encodings_e curr_enc=rx_pt_q.pop_front();
                send_enc(curr_enc);
                if (curr_enc==ENC_D2C_RX_RESULT_HND) begin
                 repeat (num_sweeps-1) begin 
                  send_enc(ENC_RX_EYE_LFSR_CLEAR); 
                  send_enc(ENC_RX_EYE_PAT_GEN);
                  send_enc(ENC_D2C_RX_RESULT_HND);
                  end
                end
                end
        end
      end
      else if (parent_rx_deskew_op)begin
          error_flag=0;
          if(!this.randomize(exit_state))  `uvm_error("RAND", "randomize failed for exit state of RECESKEW")
          if(exit_state == TO_DTC1) begin
              ltsm_encodings_e next_states_q[$] = {
                ENC_RXDESKEW_DATACENTER_HND,
                ENC_MBTRAIN_DTC1,
                  // do point_tests for on time
                ENC_D2C_TX_INIT_HND, 
                ENC_TX_EYE_LFSR_CLEAR,
                ENC_TX_EYE_PAT_GEN ,
                ENC_D2C_TX_RESULT_HND ,
                ENC_D2C_TX_END_INIT_HND,
                ENC_DTC1_END_HND,
                ENC_MBTRAIN_DATATRAINVREF,
                ENC_VALTRAINVREF_END_HND,
                ENC_MBTRAIN_RXDESKEW,
                ENC_RXDESKEW_EQ_PRESET_HND,
                ENC_RXDESKEW_DESKEW_OP};

              while(next_states_q.size() > 0) begin
                  send_enc(next_states_q.pop_front());
                  end 
          end
          else if (exit_state == TO_TRAINERROR) begin
            send_enc(ENC_RXDESKEW_TRAIN_ERROR_HND);
            error_flag =1;
            break;
          end
      end

      end

      if(error_flag) begin
        `uvm_info(get_type_name(), "Running TRAINERROR sequence", UVM_MEDIUM)
        send_enc(ENC_TRAINERROR);
        send_enc(ENC_TRAINERROR_WAIT);
      end
  endtask
endclass