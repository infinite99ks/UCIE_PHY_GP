//----------------------------------------------------------------------
// - the predictor only looks at the transaction inputs 
// - the predictor ignores any sampled outputs 
// - the predictor will predict and write the expected output
//----------------------------------------------------------------------

class egr_predictor extends uvm_subscriber #(tx_rx_item);
  `uvm_component_utils(egr_predictor) 
  
  uvm_analysis_port #(phylink_burst_item) exp_phylink_ap; // Expected messages to the phylink interface.

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction 

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    exp_phylink_ap = new("exp_phylink_ap", this);
  endfunction 

  function void write(tx_rx_item t); 
    int idx = -1;
    phylink_burst_item tr = phylink_burst_item::type_id::create("tr");
    // Messages 9'h189 and 9'h181 has the same encoding
    logic[8:0] encoding = (t.enc === 9'h189)? 9'h181 : t.enc;
    for (int i = 0; i < CAT_N; i++) begin
      if(CAT_ENC[i] === encoding && CAT_DEST_TX[i] == (t.side == RX)) begin
        idx = i;
        break;
      end
    end
    if(idx == -1) begin
      tr.words[$][39:32] = 8'b0000_0000;
      tr.words[$][21:14] = 8'b0000_0000;
      tr.words[$][4:0] = 5'b1_0101;
    end
    else begin
      tr.words[$][21:14] = CAT_KEY[idx][20:13];
      tr.words[$][39:32] = CAT_KEY[idx][12:5];
      tr.words[$][4:0] = CAT_KEY[idx][4:0];
    end
    tr.words[$][63] =(tr.words[$][4:0] === 5'b11011)? ^(t.data):1'b0;
    tr.words[$][61:59] = 3'b000;
    tr.words[$][58:56] = 3'b110;
    tr.words[$][55:40] = t.info;
    tr.words[$][31:29] = 3'b010;
    tr.words[$][28:22] = 7'b000_0000;
    tr.words[$][13:5] = 9'b0_0000_0000;
    tr.words[$][62] = ^(tr.words[$][61:0]);
    exp_phylink_ap.write(tr);
    if(tr.words[$][4:0] === 5'b11011) begin
      tr = phylink_burst_item::type_id::create("tr");
      tr.words[$][63:0] = t.data;
      exp_phylink_ap.write(tr);
    end
  endfunction 
endclass
