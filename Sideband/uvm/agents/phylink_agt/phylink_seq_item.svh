class phylink_seq_item extends uvm_sequence_item; 
  `uvm_object_utils(phylink_seq_item)
  
//  typedef enum {packet, raw} kind_e; // Now defined in the package,
    kind_e kind = packet;
    rand bit [4: 0] opcode;
    rand bit [7: 0] msgcode;
    rand bit [7: 0] subcode;
    bit [2: 0] srcid = 3'b010;
    bit [2: 0] dstid = 3'b110;
    rand bit [15: 0] info;
    rand bit [63: 0] data;
    bit [6: 0] rsvd_mid = 'b0;
    bit [8: 0] rsvd_lo = 'b0;
    bit [2: 0] rsvd_hi = 'b0;
    rand bit has_data;
    bit cp, dp;
    rand bit [63: 0] hdr_flip, data_flip;
    rand int unsigned gap_hd = 32;
    rand int unsigned gap_msg = 32;
    bit o_sb_cur_msg_done;

    // Raw mode.
    bit raw_bits[$]; // No size, filled by sequence.
    
    rand int unsigned phase_ps = 0; // 0 to 1249 ps. Phase offset in picoseconds.
    rand int ppm = 0; // signed. Frequency offset in parts per million.

    // Constraints. 
    // Soft for opcode, gaps and flips so we can edit them with a randomize call.
    constraint op_code { soft opcode inside {5'b10010, 5'b11011};}
    constraint gaps {soft gap_hd inside {[32:200]};
                        soft gap_msg inside {[32:200]};}
    constraint flips {soft hdr_flip == 0;
                        soft data_flip == 0;}
    constraint has_data_field {
        soft has_data == (opcode == 5'b11011);
    }
    constraint on_has_data { if(!has_data){
                                data == 'b0;
                            }}
    
    constraint phase_constraints {
        soft phase_ps == 0;
        soft ppm == 0;
    }

    constraint catalogue_c {
    {msgcode, subcode, opcode} inside {CAT_KEY};
    }

    function new (string name="phylink_seq_item");
        super.new(name);
    endfunction

    function void calc_parity();
        bit [61: 0] field_vector = {opcode, rsvd_lo, msgcode, rsvd_mid, srcid,
                                    subcode, info, dstid, rsvd_hi};
        cp = ^field_vector;
        dp = (has_data) ? ^data : 1'b0;
    endfunction

    function void post_randomize(); // In order to calculate the parity AFTER the randomization.
        calc_parity();
    endfunction

    function void hdr_pack(output bit list[]); // Our BFM expects a dynamic array.
        bit[63: 0] word;
        calc_parity();
        list = new [64];
        word =   {dp, cp, rsvd_hi, dstid,
                            info, subcode, srcid,
                            rsvd_mid, msgcode, rsvd_lo,
                            opcode};
        word = word ^ hdr_flip;
        for(int i = 0; i<64; i++) begin
            list[i] = word[i];
        end
    endfunction

    function void data_pack(output bit list[]); // Our BFM expects a dynamic array.
        bit[63: 0] word;
        if(!has_data) list = new [0]; // Returning an empty list.
        else begin
            list = new [64];
            word = data^data_flip;
            for(int i = 0; i<64; i++) begin
                list[i] = word[i];
            end
        end
    endfunction

    function void unpack_bit(input bit serial_in, output bit done, inout int counter);
        if(counter >= 0 && counter < 5) begin
            opcode = {serial_in, opcode[4:1]};
            if(counter == 4)
                has_data = (opcode == 5'b11011);
        end
        else if(counter >= 5 && counter < 14)
            rsvd_lo  = {serial_in, rsvd_lo[8:1]};
        else if(counter >= 14 && counter < 22)
            msgcode = {serial_in, msgcode[7:1]};
        else if(counter >= 22 && counter < 29)
            rsvd_mid = {serial_in, rsvd_mid[6:1]};
        else if(counter >= 29 && counter < 32)
            srcid = {serial_in, srcid[2:1]};
        else if(counter >= 32 && counter < 40)
            subcode = {serial_in, subcode[7:1]};
        else if(counter >= 40 && counter < 56)
            info = {serial_in, info[15:1]};
        else if(counter >= 56 && counter < 59)
            dstid = {serial_in, dstid[2:1]};
        else if(counter >= 59 && counter < 62)
            rsvd_hi = {serial_in, rsvd_hi[2:1]};
        else if(counter == 62)
            cp = serial_in;
        else if (counter == 63)
            dp = serial_in;
        else if(counter >= 64 && counter < 128)
            data = {serial_in, data[63:1]};

        if ((counter == 63 && !has_data) || counter == 127) begin
            counter = 0;
            done = 1'b1;
        end
        else begin
            counter = counter + 1;
            done = 1'b0;
        end
    endfunction

    function void do_copy(uvm_object rhs);
        phylink_seq_item tr;
        if(!$cast(tr, rhs)) `uvm_fatal("phylink_seq_item", "ILLEGAL do_copy() cast")
        super.do_copy(rhs);
        kind = tr.kind;
        opcode = tr.opcode;
        msgcode = tr.msgcode;
        subcode = tr.subcode;
        srcid = tr.srcid;
        dstid = tr.dstid;
        info = tr.info;
        data = tr.data;
        rsvd_mid = tr.rsvd_mid;
        rsvd_lo = tr.rsvd_lo;
        rsvd_hi = tr.rsvd_hi;
        has_data = tr.has_data;
        cp = tr.cp;
        dp = tr.dp;
        hdr_flip = tr.hdr_flip;
        data_flip = tr.data_flip;
        gap_hd = tr.gap_hd;
        gap_msg = tr.gap_msg;
        raw_bits = tr.raw_bits;
        phase_ps = tr.phase_ps;
        ppm = tr.ppm;
        o_sb_cur_msg_done = tr.o_sb_cur_msg_done;
    endfunction

    virtual function string convert2string();
        string s;
        if(kind == raw) begin
            $sformat(s, "FIELDS: KIND: %0s | RAW_BITS: %0d | GAP_MSG: %0d | PHASE_PS: %0d | PPM: %0d", kind.name(), raw_bits.size(),gap_msg, phase_ps, ppm);
        end
        else begin
            $sformat(s, "FIELDS: KIND:%0s | OPCODE: %0b | MSGCODE: %0h | SUBCODE: %0h | SRCID: %0b | DSTID: %0b  | INFO: %0h | DATA: %0h | HAS_DATA = %0b | CP = %0b | DP: %0b | GAP_HDR: %0d | GAP_MSG: %0d | HDR_FLIP: %0h | DATA_FLIP: %0h | PPM: %0d | PHASE_PS: %0d | o_sb_cur_msg_done: %0b", kind.name(), opcode, msgcode, subcode, srcid, dstid, info, 
            data, has_data, cp, dp, gap_hd, gap_msg, hdr_flip, data_flip, ppm, phase_ps, o_sb_cur_msg_done);
        end
        return s;
    endfunction
endclass