//----------------------------------------------------------------------
// IE_01: Request and response exchange (full-duplex).
// - Runs bring-up once, then tests 3 pairs: SBINIT done, MBINIT.PARAM
//   (with 64-bit data), and TRAINERROR entry.
// - Each pair runs in both FSM directions (TX FSM req out / resp in,
//   RX FSM req in / resp out) across 3 incoming start windows
//   (before, during, after outgoing packet), repeated 10 times each.
// - Checked by egr_sbd, ing_sbd, and BFM / ing_sva assertions.
//----------------------------------------------------------------------
class ie_01_vseq extends ie_base_vseq;
    `uvm_object_utils(ie_01_vseq)

    function new(string name = "ie_01_vseq");
        super.new(name);
    endfunction

    task body();
        sb_bringup_vseq bringup;
        int req_idx[3], rsp_idx[3];
        int out_i, in_i;
        side_e s;
        super.body();

        bringup = sb_bringup_vseq::type_id::create("bringup");
        bringup.start(p_sequencer);

        req_idx[0] = find_key(21'h12A032); rsp_idx[0] = find_key(21'h134032); // SBINIT done
        req_idx[1] = find_key(21'h14A01B); rsp_idx[1] = find_key(21'h15401B); // MBINIT.PARAM (data)
        req_idx[2] = find_key(21'h1CA012); rsp_idx[2] = find_key(21'h1D4012); // TRAINERROR entry

        for (int p = 0; p < 3; p++) begin
            for (int dir = 0; dir < 2; dir++) begin        // 0 = TX FSM, 1 = RX FSM
                for (int win = 0; win < 3; win++) begin    // 0 = BEFORE, 1 = DURING, 2 = AFTER
                    repeat (10) begin
                        out_i = (dir == 0) ? req_idx[p] : rsp_idx[p];
                        in_i  = (dir == 0) ? rsp_idx[p] : req_idx[p];
                        s     = (dir == 0) ? TX : RX;
                        fork
                            begin
                                if (win == 0) #($urandom_range(20, 60) * 1ns);
                                send_out(out_i, s);
                            end
                            begin
                                if (win == 1)      #($urandom_range(120, (p == 1) ? 290 : 175) * 1ns);
                                else if (win == 2) #($urandom_range(380, 450) * 1ns);
                                send_in(in_i);
                            end
                        join
                            if (ie_cov != null) ie_cov.sample_ie01(p, dir, win);
                    end
                end
            end
        end

        send_ltsm(ltsm_seq_item::WAIT_CYCLES, 0, 1000, 50);
    endtask
endclass