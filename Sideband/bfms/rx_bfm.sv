interface rx_bfm (
    input logic i_clk,
    input logic i_800MHz_clk,
    input logic i_reset
);
    timeunit 1ns;
    timeprecision 1ps;

    // TB -> DUT
    logic        i_rx_sb_req   = 1'b0;
    logic        i_rx_sb_rsp   = 1'b0;
    logic        i_rx_sb_done  = 1'b0;
    logic [63:0] i_rx_data     = '0;
    logic [8:0]  i_rx_encoding = '0;
    logic [15:0] i_rx_info     = '0;

    // DUT -> TB
    logic        o_sb_rx_req;
    logic        o_sb_rx_rsp;
    logic [63:0] o_rx_data;
    logic [8:0]  o_rx_decoding;
    logic [15:0] o_rx_info;
    logic        o_rx_valid;
    logic        o_sb_rx_done;

    task drive_req_rsp(input logic [8:0]  enc,
                   input logic [15:0] info,
                   input logic [63:0] data,
                   input int unsigned hold = 2,
                   input int unsigned gap  = 1,
                   input bit req = 1'b1,
                   input bit rsp = 1'b0);
       // TODO: Drive the request/response handshake.
    endtask

   task pulse_done(input int unsigned delay_cycles = 0);
        // TODO: Acknowledge the pending RX delivery.
    endtask

    task withhold_done(input bit on);
        // TODO: Enable or disable RX acknowledgments.
    endtask

    modport driver_mp (
        input i_clk, i_800MHz_clk, i_reset,
              o_sb_rx_req, o_sb_rx_rsp, o_rx_valid, o_sb_rx_done,
        output i_rx_sb_done,
        import drive_req_rsp, pulse_done, withhold_done
    );

    modport monitor_mp (
        input i_clk, i_800MHz_clk, i_reset,
              i_rx_sb_req, i_rx_sb_rsp, i_rx_sb_done,
              i_rx_encoding, i_rx_info, i_rx_data,
              o_sb_rx_req, o_sb_rx_rsp, o_sb_rx_done,
              o_rx_decoding, o_rx_info, o_rx_data, o_rx_valid
    );

endinterface