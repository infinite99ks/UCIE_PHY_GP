// =============================================================================
// Error Summary Catcher & Observer
// Intercepts all UVM_ERROR / UVM_FATAL reports from the scoreboard and SVA
// modules, tracks the active LTSM state (+ parent state for eye substates),
// aggregates counts by (Source, State, ID, Reason), and prints a summary table
// to the transcript in final_phase().
// =============================================================================

class error_summary_catcher extends uvm_report_catcher;
    virtual ltsm_if  ltsm_vif;
    ltsm_encodings_e parent_state = ENC_RESET;
    ltsm_encodings_e last_mon_state = ENC_RESET;

    typedef struct {
        string source; // "SCOREBOARD", "ASSERTION", or "OTHER"
        string state;
        string id;
        string reason;
        int    count;
    } err_entry_t;

    err_entry_t entries[string];
    int         state_sb_cnt[string];
    int         state_sva_cnt[string];
    int         state_other_cnt[string];

    int total_sb_errors    = 0;
    int total_sva_errors   = 0;
    int total_other_errors = 0;

    function new(string name = "error_summary_catcher");
        super.new(name);
    endfunction

    static function bit is_parent_state(ltsm_encodings_e enc);
        case (enc)
            ENC_RESET, ENC_SBINIT, ENC_MBINIT_PARAM, ENC_MBINIT_CAL,
            ENC_MBINIT_REPAIRCLK, ENC_MBINIT_REPAIRVAL, ENC_MBINIT_REVERSAL,
            ENC_MBINIT_REPAIRMB, ENC_MBTRAIN_VALVREF, ENC_MBTRAIN_DATAVREF,
            ENC_MBTRAIN_DTC1, ENC_MBTRAIN_RXCLKCAL, ENC_MBTRAIN_VALTRAINVREF,
            ENC_MBTRAIN_RXDESKEW, ENC_MBTRAIN_DTC2, ENC_MBTRAIN_LINKSPEED,
            ENC_MBTRAIN_REPAIR, ENC_MBTRAIN_SPEEDIDLE, ENC_MBTRAIN_TXSELFCAL,
            ENC_PHYRETRAIN, ENC_TRAINERROR, ENC_MBTRAIN_VALTRAINCENTER,
            ENC_MBTRAIN_DATATRAINVREF, ENC_LINKINIT, ENC_ACTIVE, ENC_L1: begin
                return 1'b1;
            end
            default: return 1'b0;
        endcase
    endfunction

    // Called from LTSM monitor subscriber on each i_clk_l cycle (matches sb_predictor)
    function void track_state(ltsm_encodings_e enc, logic rst = 1'b0);
        if (rst) begin
            last_mon_state = ENC_RESET;
            parent_state   = ENC_RESET;
        end else begin
            last_mon_state = enc;
            if (is_parent_state(enc)) begin
                parent_state = enc;
            end
        end
    endfunction

    // Helper: return index of first occurrence of sub in str, or -1 if not found
    static function int find_substr(string str, string sub);
        int slen = str.len();
        int klen = sub.len();
        if (klen == 0 || klen > slen) return -1;
        for (int i = 0; i <= slen - klen; i++) begin
            if (str.substr(i, i + klen - 1) == sub) return i;
        end
        return -1;
    endfunction

    // Helper: check if str starts with prefix
    static function bit starts_with(string str, string prefix);
        if (str.len() < prefix.len()) return 1'b0;
        return (str.substr(0, prefix.len() - 1) == prefix);
    endfunction

    // Helper: trim leading/trailing spaces and newlines
    static function string trim_str(string s);
        int lo = 0;
        int hi = s.len() - 1;
        while (lo <= hi && (s.getc(lo) == " " || s.getc(lo) == "\t" || s.getc(lo) == "\n" || s.getc(lo) == "\r")) lo++;
        while (hi >= lo && (s.getc(hi) == " " || s.getc(hi) == "\t" || s.getc(hi) == "\n" || s.getc(hi) == "\r")) hi--;
        if (lo > hi) return "";
        return s.substr(lo, hi);
    endfunction

    // Helper: build a separator string cleanly without packed-vector replication warnings
    static function string repeat_char(string ch, int n);
        string res = "";
        for (int i = 0; i < n; i++) res = {res, ch};
        return res;
    endfunction

    // Helper: format an LTSM encoding with parent state context for eye substates
    function string format_enc(ltsm_encodings_e enc);
        if (enc[8:7] == 2'b11) begin
            return $sformatf("%s -> %s", parent_state.name(), enc.name());
        end
        return enc.name();
    endfunction

    // Helper: check if a state name string is an eye substate
    static function bit is_eye_state_name(string st);
        return (starts_with(st, "ENC_D2C_") ||
                starts_with(st, "ENC_TX_EYE_") ||
                starts_with(st, "ENC_RX_EYE_"));
    endfunction

    // Extract the state name for the error
    function string extract_state(string id, string msg);
        int pos, end_pos;
        string st;

        // 1. Scoreboard training errors embed "[STATE=ENC_...]"
        pos = find_substr(msg, "[STATE=");
        if (pos >= 0) begin
            pos += 7;
            end_pos = pos;
            while (end_pos < msg.len() && msg.getc(end_pos) != "]") end_pos++;
            if (end_pos > pos) begin
                st = msg.substr(pos, end_pos - 1);
                if (is_eye_state_name(st))
                    return $sformatf("%s -> %s", parent_state.name(), st);
                return st;
            end
        end

        // 2. Scoreboard ACTIVE errors always belong to ENC_ACTIVE
        if (starts_with(id, "SB_ACTIVE_")) begin
            return "ENC_ACTIVE";
        end

        // 3. Live DUT encoding for SVA and other runtime errors
        if (ltsm_vif != null) begin
            return format_enc(ltsm_vif.i_tx_encoding);
        end

        return format_enc(last_mon_state);
    endfunction

    // Normalize error message into a concise, groupable reason string
    static function string normalize_reason(string id, string msg);
        int pos, end_pos;
        string line;

        // Scoreboard non-ACTIVE compare: "[MISMATCH: o_data_out[...] o_valid ] [STATE=...]"
        if (id == "ERROR") begin
            pos = find_substr(msg, "[MISMATCH:");
            if (pos >= 0) begin
                pos += 10;
                end_pos = pos;
                while (end_pos < msg.len() && msg.getc(end_pos) != "]") end_pos++;
                if (end_pos > pos) begin
                    return $sformatf("Mismatch on %s", trim_str(msg.substr(pos, end_pos - 1)));
                end
            end
        end

        // Scoreboard ACTIVE errors
        if (id == "SB_ACTIVE_MISMATCH")   return "ACTIVE beat data/valid mismatch";
        if (id == "SB_ACTIVE_TRUNC")      return "ACTIVE flit truncated early";
        if (id == "SB_ACTIVE_UNEXP")      return "Unexpected ACTIVE flit (rdi_expfifo empty)";
        if (id == "SB_ACTIVE_VALID")      return "o_valid is X/Z during ACTIVE idle";
        if (id == "SB_ACTIVE_IDLE")       return "ACTIVE idle data mismatch";
        if (id == "SB_ACTIVE_INCOMPLETE") return "End of test mid-flit (incomplete ACTIVE flit)";
        if (id == "SB_ACTIVE_DROPPED")    return "Expected ACTIVE flit(s) never transmitted";
        if (id == "SB_ACTIVE_CLK") begin
            pos = find_substr(msg, ":");
            if (pos > 0) return trim_str(msg.substr(0, pos - 1));
            return "ACTIVE clock/track error";
        end

        // Take only the first line for SVA / general messages
        pos = find_substr(msg, "\n");
        line = (pos > 0) ? trim_str(msg.substr(0, pos - 1)) : trim_str(msg);

        // Normalize dynamic SVA messages so identical assertions aggregate cleanly
        if (starts_with(line, "TX-INT-06: x16"))             return "TX-INT-06: x16 lane_map_code decode mismatch";
        if (starts_with(line, "TX-INT-06: x8"))              return "TX-INT-06: x8 lane_map_code decode mismatch";
        if (starts_with(line, "TX-INT-06: x4"))              return "TX-INT-06: x4 lane_map_code decode mismatch";
        if (starts_with(line, "TX-INT-10: lane_out["))       return "TX-INT-10: lane_out mismatch or illegal mux sel";
        if (starts_with(line, "TX-INT-07: stage "))          return "TX-INT-07: shift register stage data_out mismatch";
        if (starts_with(line, "TX-INT-21: o_cur_msg_done=")) return "TX-INT-21: o_cur_msg_done mismatch";
        if (starts_with(line, "TX-INT-22: o_active="))       return "TX-INT-22: o_active did not match state";

        pos = find_substr(line, ": map=");
        if (pos > 0) return trim_str(line.substr(0, pos - 1));

        pos = find_substr(line, ": no_data=");
        if (pos > 0) return trim_str(line.substr(0, pos - 1));

        pos = find_substr(line, " (now=");
        if (pos > 0) return trim_str(line.substr(0, pos - 1));

        pos = find_substr(line, " (state=");
        if (pos > 0) return trim_str(line.substr(0, pos - 1));

        return line;
    endfunction

    virtual function action_e catch();
        uvm_severity sev = get_severity();
        string id, msg, source, state, reason, key;

        if (sev != UVM_ERROR && sev != UVM_FATAL) begin
            return THROW;
        end

        id  = get_id();
        msg = get_message();

        // Skip scoreboard's final summary banner ("FAILED") so it isn't double-counted as a DUT error
        if (id == "FAILED") begin
            return THROW;
        end

        if (id == "ERROR" || starts_with(id, "SB_")) begin
            source = "SCOREBOARD";
            total_sb_errors++;
        end else if (starts_with(id, "SVA_")) begin
            source = "ASSERTION";
            total_sva_errors++;
        end else begin
            source = "OTHER";
            total_other_errors++;
        end

        state  = extract_state(id, msg);
        reason = normalize_reason(id, msg);

        if (source == "SCOREBOARD") begin
            if (!state_sb_cnt.exists(state)) state_sb_cnt[state] = 0;
            state_sb_cnt[state]++;
        end else if (source == "ASSERTION") begin
            if (!state_sva_cnt.exists(state)) state_sva_cnt[state] = 0;
            state_sva_cnt[state]++;
        end else begin
            if (!state_other_cnt.exists(state)) state_other_cnt[state] = 0;
            state_other_cnt[state]++;
        end

        key = {source, "|", state, "|", id, "|", reason};
        if (entries.exists(key)) begin
            entries[key].count++;
        end else begin
            err_entry_t e;
            e.source = source;
            e.state  = state;
            e.id     = id;
            e.reason = reason;
            e.count  = 1;
            entries[key] = e;
        end

        return THROW;
    endfunction

    function void print_section(string title, string target_source, ref string out);
        string k;
        bit found = 1'b0;
        out = {out, $sformatf("\n--- %s ---\n", title)};
        out = {out, $sformatf("%-42s | %-7s | %-24s | %s\n", "STATE", "COUNT", "ID", "REASON")};
        out = {out, repeat_char("-", 115), "\n"};
        if (entries.first(k)) begin
            do begin
                if (entries[k].source == target_source) begin
                    found = 1'b1;
                    out = {out, $sformatf("%-42s | %-7d | %-24s | %s\n",
                                          entries[k].state,
                                          entries[k].count,
                                          entries[k].id,
                                          entries[k].reason)};
                end
            end while (entries.next(k));
        end
        if (!found) begin
            out = {out, "  (none)\n"};
        end
    endfunction

    function void print_summary();
        int total_all = total_sb_errors + total_sva_errors + total_other_errors;
        string out = "";
        string st;
        bit all_states[string];

        out = {out, "\n", repeat_char("=", 115), "\n"};
        out = {out, "                         SCOREBOARD & ASSERTION ERROR SUMMARY\n"};
        out = {out, repeat_char("=", 115), "\n"};
        out = {out, $sformatf("  Scoreboard Errors : %0d\n", total_sb_errors)};
        out = {out, $sformatf("  Assertion Errors  : %0d\n", total_sva_errors)};
        if (total_other_errors > 0)
            out = {out, $sformatf("  Other UVM Errors  : %0d\n", total_other_errors)};
        out = {out, $sformatf("  Total Errors      : %0d\n", total_all)};

        if (total_all == 0) begin
            out = {out, "\n  PASS: No scoreboard or assertion errors were hit.\n"};
            out = {out, repeat_char("=", 115), "\n"};
            `uvm_info("ERR_SUMMARY", out, UVM_NONE)
            return;
        end

        // Collect all unique states that had errors
        if (state_sb_cnt.first(st))    do all_states[st] = 1'b1; while (state_sb_cnt.next(st));
        if (state_sva_cnt.first(st))   do all_states[st] = 1'b1; while (state_sva_cnt.next(st));
        if (state_other_cnt.first(st)) do all_states[st] = 1'b1; while (state_other_cnt.next(st));

        // Per-state rollup
        out = {out, "\n--- STATES WITH ERRORS ---\n"};
        out = {out, $sformatf("%-42s | %-12s | %-12s | %-10s\n", "STATE", "SCOREBOARD", "ASSERTIONS", "TOTAL")};
        out = {out, repeat_char("-", 85), "\n"};
        if (all_states.first(st)) begin
            do begin
                int sb_n  = state_sb_cnt.exists(st)    ? state_sb_cnt[st]    : 0;
                int sva_n = state_sva_cnt.exists(st)   ? state_sva_cnt[st]   : 0;
                int oth_n = state_other_cnt.exists(st) ? state_other_cnt[st] : 0;
                out = {out, $sformatf("%-42s | %-12d | %-12d | %-10d\n",
                                      st, sb_n, sva_n, sb_n + sva_n + oth_n)};
            end while (all_states.next(st));
        end

        // Detailed breakdown by source
        print_section("SCOREBOARD ERROR BREAKDOWN", "SCOREBOARD", out);
        print_section("ASSERTION ERROR BREAKDOWN",  "ASSERTION",  out);
        if (total_other_errors > 0) begin
            print_section("OTHER UVM ERROR BREAKDOWN", "OTHER", out);
        end

        out = {out, repeat_char("=", 115), "\n"};
        `uvm_info("ERR_SUMMARY", out, UVM_NONE)
    endfunction
endclass


// Lightweight UVM subscriber that keeps the catcher's parent_state synced
// with the LTSM monitor and prints the summary at the end of simulation.
class error_summary_observer extends uvm_subscriber #(ltsm_seq_item);
    `uvm_component_utils(error_summary_observer)

    error_summary_catcher catcher;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        catcher = new("error_summary_catcher");
        if (!uvm_resource_db#(virtual ltsm_if)::read_by_name(get_full_name(), "ltsm_vif", catcher.ltsm_vif, this)) begin
            `uvm_warning("ERR_SUMMARY", "Could not get ltsm_vif from uvm_resource_db; using monitor state only")
        end
        uvm_report_cb::add(null, catcher);
    endfunction

    virtual function void write(ltsm_seq_item t);
        if (t != null) begin
            catcher.track_state(t.i_tx_encoding, t.reset);
        end
    endfunction

    function void final_phase(uvm_phase phase);
        super.final_phase(phase);
        uvm_report_cb::delete(null, catcher);
        catcher.print_summary();
    endfunction
endclass
