module DUT_Wrapper #(
    parameter int pDATA_WIDTH   = 64,
    parameter int pNUM_LANES    = 16,
    parameter int pRDI_IN_WIDTH = 2048
) (
    // Clock and reset
    //input  logic                      i_clk_l, (remove this)
    input  logic                      i_reset,
    input  logic                      i_ref_clk,
    input  logic                      i_clk_2G, 
    // Control
    input  logic                      i_halfrate,
    input  logic                      i_lp_irdy,
    input  logic                      i_lp_valid,
    input  logic [8:0]                i_tx_encoding,
    input  logic [2:0]                i_lane_map_code,
    // Data
    input  logic [pRDI_IN_WIDTH-1:0]  i_lp_data,
    // Outputs
    output logic                      o_pl_trdy,
    output logic                      o_tx_done,
    output logic [pNUM_LANES-1:0]     o_data_out,
    output logic                      o_clk_p,
    output logic                      o_clk_n,
    output logic                      o_track,
    output logic                      o_valid,
    
    //generated tb driven clocks
    output logic o_dclk,
    output logic o_clk_l
);
    import ltsm_shared_pkg::*;
    bit clk_l;
    bit clk_d;
    
    assign o_dclk = clk_d;
    assign o_clk_l = clk_l;
    // always_latch begin 
    //     if(!i_reset || i_tx_encoding == ENC_RESET)
    //         clk_ref = i_clk_2G;

    //     else if(i_tx_encoding == ENC_MBTRAIN_SPEEDIDLE)
    //         clk_ref = i_ref_clk;
    // end

    //assign clk_ref = (i_reset && (i_tx_encoding == ENC_MBTRAIN_SPEEDIDLE))? i_clk_2G : i_dclk;
    //simplified_pll #(.FACTOR(64)) my_pll (.i_ref_clk(clk_ref), .out_clk(clk_l));
    // clk_div my_clk_div (.clk_ref(clk_ref), .clk_d(clk_d), .clk_l(clk_l));

    logic use_ref_clk = 1'b0;
    always_latch begin
        if (!i_reset || i_tx_encoding == ENC_RESET)
            use_ref_clk = 1'b0; // stay on 2 GHz
        else if (i_tx_encoding == ENC_MBTRAIN_SPEEDIDLE)
            use_ref_clk = 1'b1; // switch to high-speed i_ref_clk
    end

    //glitch free clock mux
    logic en_2g  = 1'b1;
    logic en_ref = 1'b0;

    always @(negedge i_clk_2G)  en_2g  <= ~use_ref_clk & ~en_ref;
    always @(negedge i_ref_clk) en_ref <=  use_ref_clk & ~en_2g;

    wire clk_ref = (i_clk_2G & en_2g) | (i_ref_clk & en_ref);

    //delta cycle aligned divider (div-by-1 -> clk_d, div-by-64 -> clk_l)
    clk_div my_clk_div (
        .clk_ref (clk_ref),
        .clk_d   (clk_d),
        .clk_l   (clk_l)
    );
    
    tx_path  #(
        .pDATA_WIDTH(pDATA_WIDTH),
        .pNUM_LANES(pNUM_LANES),
        .pRDI_IN_WIDTH(pRDI_IN_WIDTH)
        ) 
        dut
        (
        // Clock and reset
        .i_clk_l(clk_l),
        .i_reset(i_reset),
        .i_dclk(clk_d),
        // Control
        .i_halfrate(i_halfrate),
        .i_lp_irdy(i_lp_irdy),
        .i_lp_valid(i_lp_valid),
        .i_tx_encoding(i_tx_encoding),
        .i_lane_map_code(i_lane_map_code),
        // Data
        .i_lp_data(i_lp_data),
        // Outputs
        .o_pl_trdy(o_pl_trdy),
        .o_tx_done(o_tx_done),
        .o_data_out(o_data_out),
        .o_clk_p(o_clk_p),
        .o_clk_n(o_clk_n),
        .o_track(o_track),
        .o_valid(o_valid)
    );

endmodule