//----------------------------------------------------------------------
// - the predictor only looks at the transaction inputs 
// - the predictor ignores any sampled outputs 
// - the predictor will predict and write the expected output
//----------------------------------------------------------------------

class ing_predictor extends uvm_subscriber #(phylink_seq_item);
  `uvm_component_utils(ing_predictor) 
  
  uvm_analysis_port #(delivered_msg) exp_tx_ap; // Expected messages to the TX interface.
  uvm_analysis_port #(delivered_msg) exp_rx_ap; // Expected messages going to the RX interface.
  bit bit_q[$]; // Accumulate every bit sent on the wire.
  bit wait_data; // 2-state pairing FSM (0 = WAIT_HDR, 1 = WAIT_DATA)
  bit [63: 0] saved_hdr; // Holds the header while waiting for the data word.
  virtual ltsm_bfm ltsm_vif; // Read-only: live i_sb_init_start gate and async i_reset flush.
  
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction 

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    exp_tx_ap = new("exp_tx_ap", this);
    exp_rx_ap = new("exp_rx_ap", this);
  endfunction 

  function void flush();
    bit_q.delete();
    wait_data = 'b0;
    saved_hdr = 'b0;
  endfunction

  function void write(phylink_seq_item t); 
    bit hdr_bits[];
    bit data_bits[];
    bit [63: 0] word;

    if(ltsm_vif == null) begin
      `uvm_fatal(get_full_name(), "LTSM VIF not passed")
      return;
    end

    if(ltsm_vif.i_sb_init_start || ltsm_vif.i_reset) return;

    if(t.kind == raw) begin
      foreach (t.raw_bits[i]) begin
        bit_q.push_back(t.raw_bits[i]);
      end
    end
    else begin
      t.hdr_pack(hdr_bits);
      foreach (hdr_bits[i]) begin
        bit_q.push_back(hdr_bits[i]);
      end
      if (t.has_data) begin
        t.data_pack(data_bits);
        foreach (data_bits[i]) begin
          bit_q.push_back(data_bits[i]);
        end
      end
    end
    while (bit_q.size() >= 64) begin
      for(int i = 0; i < 64; i++) begin
        word[i] = bit_q.pop_front();
      end
      process_word(word);
    end
  endfunction 

  function void process_word(bit[63: 0] word);
    if (wait_data) begin
      decode_and_route(saved_hdr, word);
      wait_data = 'b0;
    end
    else begin
      case(word[4: 0])
        5'b10010: decode_and_route(word, 64'h0); // Header-only.
        5'b11011: begin
                    saved_hdr = word;
                    wait_data = 1'b1;
                  end
        default:  begin
                  end
      endcase
    end
  endfunction

  function void decode_and_route (bit[63: 0] hdr, bit [63: 0] data);
   
   // Mapping the hdr to make our lives easier.
    bit [4: 0] opcode = hdr[4: 0];
    bit [7: 0] msgcode = hdr[21: 14];
    bit [2: 0] srcid = hdr[31: 29];
    bit [7: 0] subcode = hdr[39:32];
    bit [15: 0] info = hdr[55: 40];
    bit [2: 0] dstid = hdr[58: 56];
    bit rx_cp = hdr[62];
    bit rx_dp = hdr[63];
    bit[20: 0] key = {msgcode, subcode, opcode};

    // Needed variables. 
    int idx[$];
    int found_idx;
    bit calc_cp;
    bit calc_dp;
    bit valid; // Valid if the calculated equal the delivered in the header.
    
    // Expected output.
    delivered_msg expected_out;

    // Checking for valid ids.
    if(srcid != 3'b010 || dstid != 3'b110) return;

    // Matching the key in the catalogue.
    idx = CAT_KEY.find_first_index with (item == key);
    found_idx = (idx.size() > 0) ? idx[0] : -1;
    if(found_idx == -1) return;
    
    // Calculating the parity.
    calc_cp = ^hdr[61: 0];
    calc_dp = (opcode == 5'b11011) ? ^data:1'b0;
    valid = (rx_cp == calc_cp && rx_dp == calc_dp);

    // Building the expected out.
    expected_out = delivered_msg::type_id::create("expected_out");
    expected_out.side = CAT_DEST_TX[found_idx] ? TX : RX;
    expected_out.decoding = CAT_DEC[found_idx];
    expected_out.is_req = CAT_IS_REQ[found_idx];
    expected_out.is_rsp = !CAT_IS_REQ[found_idx];
    expected_out.info = info;
    expected_out.data = data;
    expected_out.valid = valid;

    if(CAT_DEST_TX[found_idx]) exp_tx_ap.write(expected_out);
    else exp_rx_ap.write(expected_out);

  endfunction


  task run_phase(uvm_phase phase);
    super.run_phase(phase);
    if(ltsm_vif == null) begin
      `uvm_fatal(get_full_name(), "LTSM VIF not connected")
       return;
    end

    forever begin
      @(posedge ltsm_vif.i_reset);
      flush();
    end
  endtask
  // extern function seq_item sb_calc_exp(seq_item t); 
endclass
