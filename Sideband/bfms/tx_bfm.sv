interface tx_bfm (
    input logic i_clk,
    input logic i_800MHz_clk,
    input logic i_reset
);
    timeunit 1ns;
    timeprecision 1ps;

    // TB -> DUT
    logic        i_tx_sb_req   = 1'b0;
    logic        i_tx_sb_rsp   = 1'b0;
    logic        i_tx_sb_done  = 1'b0;
    logic [63:0] i_tx_data     = '0;
    logic [8:0]  i_tx_encoding = '0;
    logic [15:0] i_tx_info     = '0;

    // DUT -> TB
    logic        o_sb_tx_req;
    logic        o_sb_tx_rsp;
    logic [63:0] o_tx_data;
    logic [8:0]  o_tx_decoding;
    logic [15:0] o_tx_info;
    logic        o_tx_valid;
    logic        o_sb_tx_done;

    task drive_req_rsp(input logic [8:0] enc,
                   input logic [15:0] info,
                   input logic [63:0] data,
                   input int unsigned hold = 2,
                   input int unsigned gap = 1,
                   input bit req = 1'b1,
                   input bit rsp = 1'b0);
        // TODO: Drive the request/response handshake.
    endtask

    task pulse_done(input int unsigned delay_cycles = 0);
        // TODO: Acknowledge the pending TX delivery.
    endtask

    task withhold_done(input bit on);
        // TODO: Enable or disable TX acknowledgments.
    endtask

    modport driver_mp (
        input i_clk, i_800MHz_clk, i_reset,
              o_sb_tx_req, o_sb_tx_rsp, o_tx_valid, o_sb_tx_done,
        output i_tx_sb_done,
        import drive_req_rsp, pulse_done, withhold_done
    );

    modport monitor_mp (
        input i_clk, i_800MHz_clk, i_reset,
              i_tx_sb_req, i_tx_sb_rsp, i_tx_sb_done,
              i_tx_encoding, i_tx_info, i_tx_data,
              o_sb_tx_req, o_sb_tx_rsp, o_sb_tx_done,
              o_tx_decoding, o_tx_info, o_tx_data, o_tx_valid
    );

endinterface