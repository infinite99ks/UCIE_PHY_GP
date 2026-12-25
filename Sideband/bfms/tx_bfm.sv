interface tx_bfm (
    input logic i_clk,
    input logic i_800MHz_clk,
    input logic i_reset
);
    timeunit 1ns;
    timeprecision 1ps;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    bit done_withheld = 1'b0;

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

    clocking cb1 @(posedge i_clk);
        default input #1step;
        input        i_tx_sb_req;
        input        i_tx_sb_rsp;
        input        i_tx_sb_done;
        input i_tx_data; 
        input  i_tx_encoding;
        input i_tx_info;
        input        o_sb_tx_req;
        input        o_sb_tx_rsp;
        input o_tx_data;
        input  o_tx_decoding;
        input o_tx_info;
        input        o_tx_valid;
        input        o_sb_tx_done;
        input i_reset;
    endclocking

    task drive_req_rsp(input logic [8:0] enc,
                   input logic [15:0] info,
                   input logic [63:0] data,
                   input int unsigned hold = 2,
                   input int unsigned gap = 1,
                   input int unsigned delay = 0,
                   input bit req = 1'b1,
                   input bit rsp = 1'b0);
        
        if (hold == 0)
            return;

        @(negedge i_clk);
        if (i_reset)
            return;

       repeat (delay) begin
            @(negedge i_clk or posedge i_reset);
            if (i_reset)
                return;
        end

        i_tx_encoding = enc;
        i_tx_info     = info;
        i_tx_data     = data;
        i_tx_sb_req   = req;
        i_tx_sb_rsp   = rsp;

        repeat (hold) begin
            @(negedge i_clk or posedge i_reset);
            if (i_reset)
                break;
        end

        i_tx_sb_req = 1'b0;
        i_tx_sb_rsp = 1'b0;

        if (!i_reset)
            repeat (gap) @(posedge i_clk);

    endtask

    task pulse_done(input int unsigned delay_cycles = 0);

        @(negedge i_clk);
        repeat (delay_cycles) @(negedge i_clk);

        if (i_reset || done_withheld ||
            (o_sb_tx_req !== 1'b1 && o_sb_tx_rsp !== 1'b1))
            return;

        i_tx_sb_done = 1'b1;
        @(negedge i_clk);
        i_tx_sb_done = 1'b0;

    endtask
    
    // Control whether pulse_done() acknowledges a pending message.
    task withhold_done(input bit on);
        done_withheld = on;
    endtask

    task sample_delivered(
        output bit          is_req,
        output bit          is_rsp,
        output logic [8:0]  decoding,
        output logic [15:0] info,
        output logic [63:0] data,
        output logic        valid,
        output time         ts
    );
        do begin
            @cb1;
        end while (cb1.i_reset || !((cb1.o_sb_tx_req || cb1.o_sb_tx_rsp) && cb1.i_tx_sb_done));

        is_req   = cb1.o_sb_tx_req;
        is_rsp   = cb1.o_sb_tx_rsp;
        decoding = cb1.o_tx_decoding;
        info     = cb1.o_tx_info;
        data     = cb1.o_tx_data;
        valid    = cb1.o_tx_valid;
        ts       = $time;
    endtask

    bit prev_edge_active = 1'b0;
    task sample_input(
        output bit          is_req,
        output bit          is_rsp,
        output logic [8:0]  encoding,
        output logic [15:0] info,
        output logic [63:0] data
    );
        forever begin
            @cb1;
            if(cb1.i_reset !== 1'b0) begin
                prev_edge_active = 1'b0;
                continue;
            end

            if(cb1.i_tx_sb_req === 1'b1 || cb1.i_tx_sb_rsp === 1'b1) begin
                if(!prev_edge_active) begin
                    is_req   = cb1.i_tx_sb_req;
                    is_rsp   = cb1.i_tx_sb_rsp;
                    encoding = cb1.i_tx_encoding;
                    info     = cb1.i_tx_info;
                    data     = cb1.i_tx_data;
                    prev_edge_active = 1'b1;
                    return;
                end
            end
            else
            prev_edge_active = 1'b0; 
        end
    endtask

    property property_1;
        @(negedge i_clk) disable iff(i_reset)
        $rose(i_tx_sb_req || i_tx_sb_rsp) |-> ##2 o_sb_tx_done;
    endproperty

    property property_2;
        @(negedge i_clk) disable iff(i_reset)
        $fell(i_tx_sb_req || i_tx_sb_rsp) |-> ##[0:1] !o_sb_tx_done;
    endproperty

    property property_3;
        @(negedge i_clk) disable iff(i_reset)
        ($past(o_sb_tx_done) && (i_tx_sb_req || i_tx_sb_rsp)) |-> o_sb_tx_done;
    endproperty
    
    assert_1: assert property (property_1)
        else `uvm_error("tx_bfm", "assert_1 failed")
    assert_2: assert property (property_2)
        else `uvm_error("tx_bfm", "assert_2 failed")
    assert_3: assert property (property_3)
        else `uvm_error("tx_bfm", "assert_3 failed")

    always_comb begin
        assert_4: assert final (i_reset !== 1'b1 || o_sb_tx_done === 1'b0)
        else $error("assert_4 failed in tx_bfm");
    end

    modport driver_mp (
        input i_clk, i_800MHz_clk, i_reset,
              o_sb_tx_req, o_sb_tx_rsp, o_tx_valid, o_sb_tx_done,
        output i_tx_sb_done,
        import drive_req_rsp, pulse_done, withhold_done
    );

    modport monitor_mp (
        clocking cb1, input i_reset,
        import sample_delivered, sample_input
    );

endinterface