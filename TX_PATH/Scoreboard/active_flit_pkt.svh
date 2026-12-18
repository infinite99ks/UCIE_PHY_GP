class active_flit_pkt extends uvm_object;
    `uvm_object_utils(active_flit_pkt)

    logic [2:0]        lane_map_code;   // width mode for this flit (for debug logs)
    int                num_bits;        // expected bits per active lane: 128 (x16), 256 (x8), 512 (x4)
    logic [511:0]      lane_bits [16];  // expected serialized bits per physical lane (bit 0 = first bit out)
    logic [15:0]       active_mask;     // 1 = active lane (compare lane_bits), 0 = degraded lane (must be Z)
    half_rate_enable_e halfrate;        // differential vs. quadrature clock mode

    function new(string name = "active_flit_pkt");
        super.new(name);
    endfunction
endclass