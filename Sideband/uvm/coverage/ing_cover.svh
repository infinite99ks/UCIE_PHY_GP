    `uvm_analysis_imp_decl(_sent)
    `uvm_analysis_imp_decl(_tx)
    `uvm_analysis_imp_decl(_rx)

class ing_cover extends uvm_component;
    `uvm_component_utils(ing_cover)
    
    uvm_analysis_imp_sent #(phylink_seq_item, ing_cover) sent_imp;
    uvm_analysis_imp_tx #(delivered_msg, ing_cover) tx_imp;
    uvm_analysis_imp_rx #(delivered_msg, ing_cover) rx_imp;

    phylink_seq_item sent_itm;
    delivered_msg deliv_itm;
    bit prev_valid = 0;
    bit prev_has_data = 0;
    bit after_idle = 0;
    int cur_idx = -1;
    int nodata_pos = -1;
    int data_pos = -1;
    int raw_n = 0;
    int raw_e = 0;
    bit cur_dest = 0; // 1: TX. 0: RX.
    int flip_pos = -1; // Single-bit index set in hdr_flip or data_flip.
    bit is_dp_flip = 0; // hdr_flop == 64'h1 << 63
    int unimpl_idx = -1; // 0..82 in CAT_UNIMPL_KEY
    bit trap_11011 = 0; // data[4: 0] == 5'b11011
    int hs_err = -1;
    int hs_idx = -1; // handshake messages.
    bit [63: 0] deliv_data; // for delivered data.
    int deliv_bit_idx;
    int swap_pos = -1;
    int deliv_bit_pos; // (0..63)
    bit deliv_bit_val; //(0 or 1)
    int deliv_msg_id; // (0 = Tx Init D to C results resp [9'h183, TX], 1 = Start Tx Init D to C eye sweep req [9'h180, RX])
    

    // ING_03: Legal header-to-data vs. message-to-message gaps (3x3 = 9 bins).
    covergroup cg_gaps_legal;
        CGL_1: coverpoint sent_itm.gap_hd
        {
            bins exact_32 = {32};
            bins exact_33 = {33};
            bins long_gap = {[34: $]};
        }

        CGL_2: coverpoint sent_itm.gap_msg
        {
            bins exact_32 = {32};
            bins exact_33 = {33};
            bins long_gap = {[34: $]}; 
        }

        cross CGL_1, CGL_2;
    endgroup


    // ING_08: Short (<32 UI) header-to-data vs. message-to-message gaps (3x3 = 9 bins).
    covergroup cg_gaps_short;
        CGS_1: coverpoint sent_itm.gap_hd
        {
            bins zero = {0};
            bins mid = {[1:30]};
            bins edge_31 = {31};
        }

        CGS_2: coverpoint sent_itm.gap_msg
        {
            bins zero = {0};
            bins mid = {[1:30]};
            bins edge_31 = {31};
        }
        
        cross CGS_1, CGS_2;
    endgroup
    
    // ING_01: All 104 implemented header-only messages + TX/RX destinations hit.
    covergroup cg_nodata;
        CGND_1: coverpoint nodata_pos
        {
            bins id[104] = {[0:103]}; // Bins for all header-only messages.
        }
        CGND_2: coverpoint cur_dest {bins rx = {0}; bins tx = {1};}
    endgroup

    // ING_02: All 8 implemented messages with data + TX/RX destinations hit.
    covergroup cg_data_sent;
        CGDS_1: coverpoint data_pos 
        {
            bins id[8] = {[0: 7]};
        }
        CGND_2: coverpoint cur_dest {bins rx = {0}; bins tx = {1};}
    endgroup

    // ING_04: Back-to-back (32-UI gap) previous -> current message-type transitions (4 bins).
    covergroup cg_b2b_trans;
        CGB2BT_1: coverpoint prev_has_data
        {
            bins vals[] = {[0: 1]};
        }
        CGB2BT_2: coverpoint sent_itm.has_data
        {
            bins bvals[] = {[0:1]}; 
        }
        cross CGB2BT_1, CGB2BT_2;
    endgroup

    // ING_05: First message type after a >=2000-UI idle period (2 bins: no-data, data).
    covergroup cg_after_idle;
        CGAI_1: coverpoint sent_itm.has_data
        {
            bins nodata = {0};
            bins data = {1};
        }
    endgroup

    // ING_06 / ING_07: Short-burst (N in 1..63) and long-burst (64 + E, E in 1..63) lengths.
    covergroup cg_raw_len;
        CGRL_SHORT_BURST: coverpoint raw_n iff (raw_n > 0)
        {
            bins one = {1};
            bins mid = {[2: 62]};
            bins edge_63 = {63};
        }

        CGRL_LONG_BURST: coverpoint raw_e iff (raw_e > 0)
        {
            bins one = {1};
            bins mid = {[2: 62]};
            bins edge_63 = {63};
        } 
    endgroup

    // ING_16: Valid (CP, DP) even-parity combinations accepted (DP=0 for header-only; all 4 for data).
    covergroup cg_parity_ok;
        CGPO_1: coverpoint sent_itm.cp
        {
            bins vals[] = {[0:1]};
        }

        CGPO_2: coverpoint sent_itm.dp
        {
            bins vals[] = {[0:1]};
        }

        cross CGPO_1, CGPO_2;
    endgroup

    // ING_14: Single-bit flips across all 58 CP-covered header bits [5:62] x message kind (116 bins).
    covergroup cg_hdr_flip;
        CGHF_1: coverpoint flip_pos
        {
            bins pos[58] = {[5:62]};
        }
        CGHF_2: coverpoint sent_itm.has_data 
        {
            bins vals[] = {[0:1]};
        }
        cross CGHF_1, CGHF_2;
    endgroup

    // ING_15: Single-bit flips across all 64 data bits [0:63], plus DP bit (63) flip on both kinds.
    covergroup cg_data_flip;
        CGHF_1: coverpoint flip_pos iff (!is_dp_flip)
        {
            bins pos[64] = {[0:63]};
        }
        CGHF_2: coverpoint sent_itm.has_data iff (is_dp_flip)
        {
            bins vals[] = {[0:1]};
        }
    endgroup

    // ING_17: All 112 implemented messages sent with the opposite opcode (10010 <-> 11011).
    covergroup cg_swapped_op;
        CGSO: coverpoint swap_pos
        {
            bins id[112] = {[0: 111]};
        }
    endgroup
    
    // ING_18: All 63 illegal (srcid, dstid) pairs (legal pair 010/110 ignored).
    covergroup cg_id_filter;
        CGIF_1: coverpoint sent_itm.srcid
        {
            bins vals[] = {[0:7]};
        }
        CGIF_2: coverpoint sent_itm.dstid
        {
            bins vals[] = {[0: 7]};
        }
        cross CGIF_1, CGIF_2{
            ignore_bins legal = binsof(CGIF_1) intersect {3'b010} && binsof(CGIF_2) intersect {3'b110};
        }
    endgroup

    // ING_19: Random unimplemented messages across all 16 msgcode low nibbles x kind (32 bins).
    covergroup cg_unimpl_nibble;
        CGUN_1: coverpoint sent_itm.msgcode[3: 0]
        {
            bins nib[16] = {[0: 15]};
        }
        CGUN_2: coverpoint sent_itm.has_data
        {
            bins vals[] = {[0:1]};
        }
        cross CGUN_1, CGUN_2;
    endgroup

    // ING_20: All 83 spec-defined unimplemented messages in CAT_UNIMPL_KEY.
    covergroup cg_spec_unimpl;
        CGSU_1: coverpoint unimpl_idx
        {
            bins id[83] = {[0: 82]};
        }
    endgroup

    // ING_21: 5 SBINIT/TRAINERROR handshake messages x 3 corruption types (15 bins).
    covergroup cg_handshake_err;
        CGHE_1: coverpoint hs_idx
        {
            bins id[5] = {[0:4]};
        }
        CGHE_2: coverpoint hs_err
        {
            bins err[3] = {[0:2]};
        }
        cross CGHE_1, CGHE_2;
    endgroup

    // ING_11: 3 unsupported Completion opcodes x data[4:0]==5'b11011 trap (5 valid bins).
    covergroup cg_unsup_op;
        CGUO_1: coverpoint sent_itm.opcode
        {
            bins op1 = {5'b10000};
            bins op2 = {5'b10001};
            bins op3 = {5'b11001};
        }
        CGUO_2: coverpoint trap_11011
        {
            bins val[] = {[0: 1]};
        }
        cross CGUO_1, CGUO_2
        {
            ignore_bins no_data_trap = binsof(CGUO_1.op1) && binsof(CGUO_2) intersect {1};
        }
    endgroup

    // ING_09: All 8 data messages sent as standalone 64-bit headers (missing data packet).
    covergroup cg_ing09;
        CGI09_1: coverpoint data_pos
        {
            bins id[8] = {[0: 7]};
        }
    endgroup

    // ING_10: Delivered data[63:0] bit-toggle coverage (0 & 1 at all 64 bits x 2 msgs = 256 bins).
    covergroup cg_deliv_data;
        CGD_1: coverpoint deliv_bit_pos
        {
            bins pos[] = {[0: 63]};
        }

        CGD_2: coverpoint deliv_bit_val
        {
            bins pos[] = {[0: 1]};
        }

        CGD_3: coverpoint deliv_msg_id
        {
            bins pos[] = {[0: 1]};
        }
        cross CGD_1, CGD_2, CGD_3;
    endgroup

    function new(string name = "", uvm_component parent);
        super.new(name, parent);
        cg_gaps_legal = new();
        cg_gaps_short = new();
        cg_nodata = new();
        cg_b2b_trans = new();
        cg_data_sent = new();
        cg_after_idle = new();
        cg_raw_len = new();
        cg_parity_ok     = new();
        cg_hdr_flip      = new();
        cg_data_flip     = new();
        cg_swapped_op    = new();
        cg_id_filter     = new();
        cg_unimpl_nibble = new();
        cg_spec_unimpl   = new();
        cg_handshake_err = new();
        cg_unsup_op      = new();
        cg_ing09         = new();
        cg_deliv_data    = new();
    endfunction
    
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        sent_imp = new("sent_imp", this);
        tx_imp = new("tx_imp", this);
        rx_imp = new("rx_imp", this);
    endfunction

    function void write_sent(phylink_seq_item item);
        bit [63:0] w;
        bit [20:0] key;
        bit [20:0] find_key;
        bit[4: 0] opcode_flip;
        int cnt;
        int hdr_flip_cnt = 0;
        int hdr_flip_pos = -1;
        int data_flip_cnt = 0;
        int data_flip_pos = -1;

        // Reset per-transaction helper fields before classifying this item.
        sent_itm = item;
        cur_idx = -1;
        nodata_pos = -1;
        data_pos = -1;
        unimpl_idx = -1;
        swap_pos = -1;
        flip_pos = -1;
        is_dp_flip = 0;
        hs_idx = -1;
        hs_err = -1;
        raw_n = 0;
        raw_e = 0;
        trap_11011 = 0;
        `uvm_info("ING_COVER", "Taking covergroup sample...", UVM_FULL)

        // RAW items (ING_05, ING_06, ING_07, ING_09)
        if(item.kind == raw) begin
            prev_valid = 0; // A raw burst breaks back-to-back packet tracking (ING_04).

            // ING_05: Remember a >=2000-UI idle so the next packet hits cg_after_idle.
            if(item.raw_bits.size() == 0 && item.gap_msg >= 2000) after_idle = 1;
            
            // ING_06: Short burst.
            else if(item.raw_bits.size() inside {[1: 63]}) begin
                raw_n = item.raw_bits.size();
                cg_raw_len.sample();
            end

            // ING_07: Long burst.
            else if (item.raw_bits.size() inside {[65: 127]}) begin
                raw_e = item.raw_bits.size() - 64;
                cg_raw_len.sample();
            end

            // ING_09: Standalone 64-bit header from one of the 8 data messages
            else if (item.raw_bits.size() == 64) begin

                // Pack queue into vector so we can slice fields.
                foreach(item.raw_bits[i]) begin
                    w[i]  = item.raw_bits[i];
                end

                find_key = {w[21:14], w[39:32], w[4:0]}; // {msgcode, subcode, opcode}
                cnt = 0;
                foreach(CAT_KEY[i]) begin
                    if(CAT_KEY[i][4: 0] == 5'b11011) begin
                        if(CAT_KEY[i] == find_key) begin
                            data_pos = cnt; // Position among the 8 data messages.
                            cg_ing09.sample();
                            break;
                        end
                        cnt++;
                    end
                end
            end
        end

        // Packet items.
        else begin

            // ING_05: Sample the first packet arriving after a long idle period.
            if(after_idle) begin
                cg_after_idle.sample();
                after_idle = 0;
            end

            // ING_04: Sample consecutive message-type transition at minimum 32-UI gap.
            if(item.gap_msg == 32 && prev_valid) begin
                cg_b2b_trans.sample();
            end
            prev_valid = 1;
            prev_has_data = item.has_data;

            // ING_03 / ING_08: Header-to-data vs. message-to-message gap matrices.
            if(item.has_data) begin
                if(item.gap_hd >= 32 && item.gap_msg >= 32)
                    cg_gaps_legal.sample();
                else if(item.gap_hd < 32 && item.gap_msg < 32)
                    cg_gaps_short.sample();
            end

            // Look up this packet's 21-bit key in implemented and unimplemented catalogues.
            key = {item.msgcode, item.subcode, item.opcode};
            foreach(CAT_KEY[i]) begin
                if(key == CAT_KEY[i]) cur_idx = i;
            end
            foreach(CAT_UNIMPL_KEY[i]) begin
                if(key == CAT_UNIMPL_KEY[i]) unimpl_idx = i;
            end

            // ING_21: Match {msgcode, subcode} (opcode ignored so swapped-opcode hits too).
            case({item.msgcode, item.subcode})
                16'h9100: begin // SBINIT out of Reset.
                    hs_idx = 0;
                end
                16'h9501: begin // SBINIT done req.
                    hs_idx = 1;
                end
                16'h9A01: begin // SBINIT done resp.
                    hs_idx = 2;
                end
                16'hE500: begin // TRAINERROR Entry req.
                    hs_idx = 3;
                end
                16'hEA00: begin // TRAINERROR Entry resp.
                    hs_idx = 4;
                end
                default: hs_idx = -1;
            endcase

            // Count injected single-bit flips in hdr_flip and data_flip.
            for(int b = 0; b<64; b++) begin
                if(item.hdr_flip[b]) begin
                    hdr_flip_cnt++;
                    hdr_flip_pos = b;
                end
            end
            for(int b = 0; b<64; b++) begin
                if(item.data_flip[b]) begin
                    data_flip_cnt++;
                    data_flip_pos = b;
                end
            end

            // ING_01 / ING_02 / ING_16: Clean implemented message (legal IDs, no flips).
            if(cur_idx != -1 && item.srcid == 3'b010 && item.dstid == 3'b110 && hdr_flip_cnt == 0 && data_flip_cnt == 0) begin
                cur_dest = CAT_DEST_TX[cur_idx];
                cnt = 0;
                if(!item.has_data) begin
                    // Map cur_idx to position among header-only messages.
                    foreach(CAT_KEY[i]) begin
                        if(CAT_KEY[i][4: 0] == 5'b10010) begin
                            if(i == cur_idx) begin
                                nodata_pos = cnt;
                                cg_nodata.sample();
                                break;
                            end
                            cnt++;
                        end
                    end
                end
                else begin
                    // Map cur_idx to position among data messages.
                    foreach(CAT_KEY[i]) begin
                        if(CAT_KEY[i][4: 0] == 5'b11011) begin
                            if(i == cur_idx) begin
                                data_pos = cnt;
                                cg_data_sent.sample();
                                break;
                            end
                            cnt++;
                        end
                    end
                end
                cg_parity_ok.sample();
            end

            // ING_18 (+ ING_21 bad-dstid): Illegal srcid or dstid on a known message.
            else if(cur_idx != -1 && (item.srcid != 3'b010 || item.dstid!= 3'b110) ) begin
                cg_id_filter.sample();
                if(hs_idx != -1) begin
                    hs_err = 1;
                    cg_handshake_err.sample();
                end
            end

            // ING_14 (+ ING_21 header-flip): Single bit flipped in CP-covered header [5:62].
            else if(cur_idx != -1 && hdr_flip_cnt == 1 && hdr_flip_pos inside {[5: 62]}) begin
                flip_pos = hdr_flip_pos;
                cg_hdr_flip.sample();
                if(hs_idx != -1) begin
                    hs_err = 0;
                    cg_handshake_err.sample();
                end
            end

            // ING_15: Data-parity bit (header bit 63) flipped.
            else if(cur_idx != -1 && item.hdr_flip == (64'h1 << 63)) begin
                is_dp_flip = 1;
                cg_data_flip.sample();
            end

            // ING_15: Single bit flipped in the 64-bit data payload [0:63].
            else if(cur_idx != -1 && data_flip_cnt == 1) begin
                is_dp_flip = 0;
                flip_pos = data_flip_pos;
                cg_data_flip.sample();
            end

            // ING_20: Spec-defined message the RTL does not implement.
            else if(unimpl_idx != -1) begin
                cg_spec_unimpl.sample();
            end

            // ING_17 / ING_19 (+ ING_21 swapped-opcode): Unknown key with valid opcode.
            else if(cur_idx == -1 && unimpl_idx == -1 && (item.opcode == 5'b10010 || item.opcode == 5'b11011) ) begin
                opcode_flip = (item.opcode == 5'b10010) ? 5'b11011:5'b10010;
                foreach(CAT_KEY[i]) begin
                    if(CAT_KEY[i] == {item.msgcode, item.subcode, opcode_flip}) swap_pos = i;
                end

                // ING_17: Known message sent with the wrong opcode.
                if(swap_pos != -1) begin
                    cg_swapped_op.sample();
                    if(hs_idx != -1) begin
                        hs_err = 2;
                        cg_handshake_err.sample();
                    end
                end
                // ING_19: Truly unimplemented (msgcode, subcode), binned by low nibble
                else cg_unimpl_nibble.sample();
            end

            // ING_11: Unsupported Completion opcode (and whether data[4:0] mimics 5'b11011).
            else if(item.opcode inside {5'b10000, 5'b10001, 5'b11001}) begin
                trap_11011 = (item.data[4: 0] == 5'b11011);
                cg_unsup_op.sample();
            end
        end
    endfunction

    function void write_tx(delivered_msg item);
        deliv_itm = item;
        `uvm_info("ING_COVER", "Taking covergroup sample...", UVM_FULL)
        sample_deliv(item);
    endfunction

    function void write_rx(delivered_msg item);
        deliv_itm = item;
        `uvm_info("ING_COVER", "Taking covergroup sample...", UVM_FULL)
        sample_deliv(item);
    endfunction

    function void sample_deliv(delivered_msg item);
        deliv_itm = item;
        if(item.valid !== 1'b1) return;
        if(item.side == TX && item.decoding == 9'h183) deliv_msg_id = 0;
        else if(item.side == RX && item.decoding == 9'h180) deliv_msg_id = 1;
        else return;
        for(int b = 0; b < 64; b++) begin
            deliv_bit_pos = b;
            deliv_bit_val = item.data[b];
            cg_deliv_data.sample();
        end
    endfunction
endclass