//----------------------------------------------------------------------
// RDI ACTIVE flit prediction helpers (extern methods of sb_predictor)
//----------------------------------------------------------------------
parameter logic [15:0][22:0] LANE_ID_SEED = {
  23'h1BB807,  // lane 15
  23'h0277CE,  // lane 14
  23'h19CFC9,  // lane 13
  23'h010F12,  // lane 12
  23'h18C0DB,  // lane 11
  23'h1EC760,  // lane 10
  23'h0607BB,  // lane 9
  23'h1DBFBC,  // lane 8
  23'h1BB807,  // lane 7
  23'h0277CE,  // lane 6
  23'h19CFC9,  // lane 5
  23'h010F12,  // lane 4
  23'h18C0DB,  // lane 3
  23'h1EC760,  // lane 2
  23'h0607BB,  // lane 1
  23'h1DBFBC  // lane 0
};

//logic [63:0] lfsr_pattern[15:0];
logic [22:0] lfsr[64:0];


function void sb_predictor::reload_lfsr();
  for (int i = 0; i < 16; i++) begin
    lfsr_state[i] = LANE_ID_SEED[i];
  end
endfunction
function void sb_predictor::lfsr_pattern_model();
  for (int j = 0; j < 16; j++) begin
    lfsr[0] = lfsr_state[j];
    for (int i = 0; i < 64; i++) begin
      lfsr[i+1] = {
        lfsr[i][21],
        lfsr[i][22] ^ lfsr[i][20],
        lfsr[i][19:16],
        lfsr[i][22] ^ lfsr[i][15],
        lfsr[i][14:8],
        lfsr[i][22] ^ lfsr[i][7],
        lfsr[i][6:5],
        lfsr[i][22] ^ lfsr[i][4],
        lfsr[i][3:2],
        lfsr[i][22] ^ lfsr[i][1],
        lfsr[i][0],
        lfsr[i][22]
      };
      lfsr_pattern[j][i] = lfsr[i][22];

    end
    lfsr_state[j] = lfsr[64];
  end
endfunction


function active_flit_pkt sb_predictor::calc_rdi_exp(rdi_seq_item t);
  int stride, num_chunk;
  logic [511:0] b2l_bits[0:15];
  logic [511:0] scrambled_bits[0:15];
  active_flit_pkt pkt = active_flit_pkt::type_id::create("pkt");
  pkt.lane_map_code = latched_map_code;
  pkt.halfrate = cur_halfrate;
  case (latched_map_code)
    DEGRADE_TO_0_15_LANES: begin
      stride = 16;
      num_chunk = 2;
      pkt.num_bits = 128;
      pkt.active_mask = 16'hFFFF;
    end
    DEGRADE_TO_0_7_LANES: begin
      stride = 8;
      num_chunk = 4;
      pkt.num_bits = 256;
      pkt.active_mask = 16'h00FF;

    end
    DEGRADE_TO_8_15_LANES: begin
      stride = 8;
      num_chunk = 4;
      pkt.num_bits = 256;
      pkt.active_mask = 16'hFF00;
    end
    DEGRADE_TO_0_3_LANES: begin
      stride = 4;
      num_chunk = 8;
      pkt.num_bits = 512;
      pkt.active_mask = 16'h000F;
    end
    DEGRADE_TO_4_7_LANES: begin
      stride = 4;
      num_chunk = 8;
      pkt.num_bits = 512;
      pkt.active_mask = 16'h00F0;
    end
    default: return null;
  endcase
  for (int j = 0; j < 16; j++) begin
    b2l_bits[j] = 0;  //so there are no x's 
    scrambled_bits[j] = 0;
    for (int i = 0; i < num_chunk * 8; i++) begin
      b2l_bits[j][i*8+:8] = t.i_lp_data[8*(j%stride+i*stride)+:8];
    end
  end
  for (int i = 0; i < num_chunk; i++) begin
    lfsr_pattern_model();
    for (int j = 0; j < 16; j++) begin
      scrambled_bits[j][64*i+:64] = b2l_bits[j][64*i+:64] ^ lfsr_pattern[j];
    end
  end

  if (reversal_applied) begin
    for (int i = 0; i < 16; i++) begin
      pkt.lane_bits[i] = scrambled_bits[15-i];
    end
  end else begin
    for (int j = 0; j < 16; j++) begin
      pkt.lane_bits[j] = scrambled_bits[j];
    end
  end
  return pkt;
endfunction
