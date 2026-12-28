`include "uvm_macros.svh"


//Checks CDC between i_rx_sb_clk (incoming rx_data) and i_800MHz_clk (bound into u_deser)
module deser_cdc_sva #(parameter pDESER_WIDTH = 64) (
    input logic                    i_800MHz_clk,
    input logic                    i_reset,
    input logic                    i_fifo_full,
    input logic                    data_rdy_toggle,
    input logic                    o_fifo_wr_en,
    input logic [pDESER_WIDTH-1:0] o_fifo_deser_msg
);
    import uvm_pkg::*;

    //Ensures o_fifo_wr_en is strictly a 1-cycle pulse so no word is written twice.
    property p_wr_en_1cyc;
        @(posedge i_800MHz_clk) disable iff (i_reset)
        o_fifo_wr_en |=> !o_fifo_wr_en;
    endproperty
    a_wr_en_1cyc: assert property (p_wr_en_1cyc)
        else `uvm_error("deser_cdc_sva", "o_fifo_wr_en isn't exactly 1-cycle pulse")

    //Ensures every data_rdy_toggle flip produces a write pulse within 1-4 cycles (no dropped words).
    property p_toggle_to_wr_en;
        @(posedge i_800MHz_clk) disable iff (i_reset || i_fifo_full)
        $changed(data_rdy_toggle) |-> ##[1:4] o_fifo_wr_en;
    endproperty
    a_toggle_to_wr_en: assert property (p_toggle_to_wr_en)
        else `uvm_error("deser_cdc_sva", "data_rdy_toggle did not trigger o_fifo_wr_en within 4 cycles")

    //Ensures o_fifo_wr_en only fires after a real data_rdy_toggle edge (no phantom writes).
     property p_wr_en_has_toggle;
        @(posedge i_800MHz_clk) disable iff (i_reset)
        o_fifo_wr_en |-> (
            ($past(data_rdy_toggle, 1) != $past(data_rdy_toggle, 2)) ||
            ($past(data_rdy_toggle, 2) != $past(data_rdy_toggle, 3)) ||
            ($past(data_rdy_toggle, 3) != $past(data_rdy_toggle, 4)) ||
            ($past(data_rdy_toggle, 4) != $past(data_rdy_toggle, 5))
        );
    endproperty
    a_wr_en_has_toggle: assert property (p_wr_en_has_toggle)
        else `uvm_error("deser_cdc_sva", "o_fifo_wr_en fired without a recent data_rdy_toggle edge")

    //Ensures o_fifo_deser_msg stays steady while o_fifo_wr_en is high (no corrupted writes).
    property p_data_stable_at_wr;
        @(posedge i_800MHz_clk) disable iff (i_reset)
        o_fifo_wr_en |-> $stable(o_fifo_deser_msg);
    endproperty
    a_data_stable_at_wr: assert property (p_data_stable_at_wr)
        else `uvm_error("deser_cdc_sva", "o_fifo_deser_msg changed while o_fifo_wr_en was high")
endmodule


//Checks CDC between i_800MHz_clk (write side) and i_clk (read side) (bound into u_rx_deser_fifo)
module fifo_gray_sva #(parameter AW = 5) (
    input logic        i_clk_wr,
    input logic        i_clk_rd,
    input logic        i_reset,
    input logic [AW:0] wr_ptr_gray,
    input logic [AW:0] rd_ptr_gray
);
    import uvm_pkg::*;

    //Ensures write Gray pointer flips at most 1 bit per i_clk_wr edge (safe CDC to read domain).
    property p_wr_gray_1bit;
        @(posedge i_clk_wr) disable iff (i_reset)
        !$isunknown($past(wr_ptr_gray)) |-> ($countones(wr_ptr_gray ^ $past(wr_ptr_gray)) <= 1);
    endproperty
    a_wr_gray_1bit: assert property (p_wr_gray_1bit)
        else `uvm_error("fifo_gray_sva", "wr_ptr_gray changed by more than 1 bit")


    //Ensures read Gray pointer flips at most 1 bit per i_clk_rd edge (safe CDC to write domain).
    property p_rd_gray_1bit;
        @(posedge i_clk_rd) disable iff (i_reset)
        !$isunknown($past(rd_ptr_gray)) |-> ($countones(rd_ptr_gray ^ $past(rd_ptr_gray)) <= 1);
    endproperty
    a_rd_gray_1bit: assert property (p_rd_gray_1bit)
        else `uvm_error("fifo_gray_sva", "rd_ptr_gray changed by more than 1 bit")
endmodule