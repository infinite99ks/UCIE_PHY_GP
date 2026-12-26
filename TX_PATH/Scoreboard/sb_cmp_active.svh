//----------------------------------------------------------------------
// RDI ACTIVE link comparison helpers (extern methods of sb_comparator)
//----------------------------------------------------------------------

// ACTIVE per-beat checker (called 64 times per link_seq_item)
function void sb_comparator::check_active_beat(
    logic [link_seq_item::pNUM_LANES-1:0] act_data,
    logic                                 act_valid,
    logic                                 act_clk_p,
    logic                                 act_clk_n,
    logic                                 act_track
);
    // 1. Idle vs. start of a new flit (run before check_active_clk so beat 0 sets in_flit=1)
    if (!in_flit) begin
        if (act_valid === 1'b0) begin
            // ACTIVE idle: check clock/track + active lanes == 0 (TX-PATH43), degraded == Z (TX-PATH44)
            check_active_clk(act_clk_p, act_clk_n, act_track);
            check_active_idle(act_data);
            return;
        end else if (act_valid === 1'b1) begin
            // Flit started -> pop ONE expected active_flit_pkt from rdi_expfifo
            if (!rdi_expfifo.try_get(exp_pkt)) begin
                check_active_clk(act_clk_p, act_clk_n, act_track);
                `uvm_error("SB_ACTIVE_UNEXP",
                    $sformatf("DUT started ACTIVE flit but rdi_expfifo is empty! data=%4h valid=%b",
                              act_data, act_valid))
                VECT_CNT++; ERROR_CNT++;
                return;
            end
            in_flit       = 1'b1;
            bit_idx       = 0;
            valid_low_cnt = 0;
            flit_err_cnt  = 0;
            flit_cnt++;
        end else begin
            check_active_clk(act_clk_p, act_clk_n, act_track);
            `uvm_error("SB_ACTIVE_VALID",
                $sformatf("o_valid is X/Z during ACTIVE idle: data=%4h valid=%b",
                          act_data, act_valid))
            VECT_CNT++; ERROR_CNT++;
            return;
        end
    end

    // 2. Live clock & track check (TX-PATH46); in_flit is 1 here so beat 0..num_bits-1 clock errors fail this flit
    check_active_clk(act_clk_p, act_clk_n, act_track);

    // 3. Early truncation detection (TX-IO-12)
    // Normal 1111_0000 framing has at most 4 consecutive lows; 5 lows = premature stop
    if (act_valid === 1'b0) valid_low_cnt++;
    else                    valid_low_cnt = 0;

    if (valid_low_cnt >= 5 && bit_idx < exp_pkt.num_bits) begin
        `uvm_error("SB_ACTIVE_TRUNC",
            $sformatf("Flit #%0d (map=%03b) truncated early at bit %0d/%0d",
                      flit_cnt, exp_pkt.lane_map_code, bit_idx, exp_pkt.num_bits))
        VECT_CNT++; ERROR_CNT++;
        in_flit       = 1'b0;
        bit_idx       = 0;
        valid_low_cnt = 0;
        return;
    end

    // 4. Compare this UI beat against exp_pkt
    compare_beat(act_data, act_valid, exp_pkt, bit_idx);
    bit_idx++;

    // 5. End of flit (next beat with act_valid==1 immediately starts back-to-back flit)
    if (bit_idx == exp_pkt.num_bits) begin
        if (flit_err_cnt == 0) begin
            VECT_CNT++; PASS_CNT++;
            `uvm_info("SB_ACTIVE_FLIT",
                $sformatf("Flit #%0d PASSED (%0d UI, map=%03b)",
                          flit_cnt, exp_pkt.num_bits, exp_pkt.lane_map_code),
                UVM_MEDIUM)
        end
        in_flit       = 1'b0;
        bit_idx       = 0;
        valid_low_cnt = 0;
    end
endfunction

// Beat-by-beat data & valid comparison using active_mask
function void sb_comparator::compare_beat(
    logic [link_seq_item::pNUM_LANES-1:0] act_data,
    logic                                 act_valid,
    active_flit_pkt                       pkt,
    int                                   b
);
    logic [link_seq_item::pNUM_LANES-1:0] exp_data;
    logic                                 exp_valid;

    exp_valid = ((b % 8) < 4) ? 1'b1 : 1'b0;
    for (int l = 0; l < link_seq_item::pNUM_LANES; l++)
        exp_data[l] = pkt.active_mask[l] ? pkt.lane_bits[l][b] : 1'bz;

    if (act_data !== exp_data || act_valid !== exp_valid) begin
        `uvm_error("SB_ACTIVE_MISMATCH",
            $sformatf("Flit #%0d bit %0d/%0d (map=%03b) | Exp: data=%4h valid=%b | Act: data=%4h valid=%b",
                      flit_cnt, b, pkt.num_bits, pkt.lane_map_code,
                      exp_data, exp_valid, act_data, act_valid))
        VECT_CNT++; ERROR_CNT++;
        flit_err_cnt++;
    end
endfunction

// ACTIVE idle check: active lanes == 0 (TX-PATH43), degraded == Z (TX-PATH44)
function void sb_comparator::check_active_idle(logic [link_seq_item::pNUM_LANES-1:0] act_data);
    logic [link_seq_item::pNUM_LANES-1:0] exp_idle;
    case (cur_map)
        DEGRADE_TO_0_15_LANES: exp_idle = 16'h0000;
        DEGRADE_TO_0_7_LANES : exp_idle = {8'bz, 8'h00};
        DEGRADE_TO_8_15_LANES: exp_idle = {8'h00, 8'bz};
        DEGRADE_TO_0_3_LANES : exp_idle = {12'bz, 4'h0};
        DEGRADE_TO_4_7_LANES : exp_idle = {8'bz, 4'h0, 4'bz};
        default              : exp_idle = 16'bz;
    endcase
    if (act_data !== exp_idle) begin
        `uvm_error("SB_ACTIVE_IDLE",
            $sformatf("ACTIVE idle mismatch (map=%s): Exp=%4h Act=%4h",
                      cur_map.name(), exp_idle, act_data))
        VECT_CNT++; ERROR_CNT++;
    end
endfunction

// ACTIVE forwarded clock & track check (TX-PATH46)
function void sb_comparator::check_active_clk(logic act_clk_p, logic act_clk_n, logic act_track);
    if (cur_halfrate == DIFFERENTAIL_CLOCK) begin
        if (act_clk_n !== ~act_clk_p || act_track !== act_clk_p) begin
            `uvm_error("SB_ACTIVE_CLK",
                $sformatf("Diff clk/track error: clk_p=%b clk_n=%b track=%b",
                          act_clk_p, act_clk_n, act_track))
            VECT_CNT++; ERROR_CNT++;
            if (in_flit) flit_err_cnt++;
        end else if (clk_ref_valid && act_clk_p !== ~prev_clk_p) begin
            `uvm_error("SB_ACTIVE_CLK",
                $sformatf("Diff clk did not toggle: prev=%b cur=%b",
                          prev_clk_p, act_clk_p))
            VECT_CNT++; ERROR_CNT++;
            if (in_flit) flit_err_cnt++;
        end
        prev_clk_p    = act_clk_p;
        if (act_clk_p === 1'b1) clk_ref_valid = 1'b1;
    end else begin
        logic [1:0] cur_quad = {act_clk_p, act_clk_n};
        logic [1:0] exp_quad;
        case (prev_quad)
            2'b00  : exp_quad = 2'b10;
            2'b10  : exp_quad = 2'b11;
            2'b11  : exp_quad = 2'b01;
            2'b01  : exp_quad = 2'b00;
            default: exp_quad = 2'b00;
        endcase
        if (act_track !== act_clk_p) begin
            `uvm_error("SB_ACTIVE_CLK",
                $sformatf("Quad track error: clk_p=%b track=%b",
                          act_clk_p, act_track))
            VECT_CNT++; ERROR_CNT++;
            if (in_flit) flit_err_cnt++;
        end else if (clk_ref_valid && cur_quad !== exp_quad) begin
            `uvm_error("SB_ACTIVE_CLK",
                $sformatf("Quad phase error: prev=%2b exp=%2b act=%2b",
                          prev_quad, exp_quad, cur_quad))
            VECT_CNT++; ERROR_CNT++;
            if (in_flit) flit_err_cnt++;
        end
        prev_quad     = cur_quad;
        if (cur_quad !== 2'b00) clk_ref_valid = 1'b1;
    end
endfunction
