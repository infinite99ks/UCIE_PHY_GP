class ltsm_seq_item extends uvm_sequence_item;
  `uvm_object_utils(ltsm_seq_item)

  typedef enum {
      NONE,           // Default value(0) used by monitor items and catches uninitialized driver items instead of triggering RESET
      RESET,
      SET_INIT_START,
      PULSE_TIMER,
      WAIT_READY,
      WAIT_CYCLES
  } ltsm_operation_e;

  ltsm_operation_e operation;
  int unsigned reset_cycles=3;
  bit init_start=1'b0;
  int unsigned timeout_cycles = 1000;
  int unsigned wait_cycles = 1;


  // Signals sampled by the monitor.
  logic i_reset;
  logic i_sb_init_start;
  logic i_timer_1ms;
  logic o_sb_ready;

  function new (string name="ltsm_seq_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    ltsm_seq_item tr;
    if(!$cast(tr, rhs)) `uvm_fatal("ltsm_seq_item", "ILLEGAL do_copy() cast")
    super.do_copy(rhs);
    operation       = tr.operation;
    reset_cycles    = tr.reset_cycles;
    init_start      = tr.init_start;
    timeout_cycles  = tr.timeout_cycles;
    i_reset         = tr.i_reset;
    i_sb_init_start = tr.i_sb_init_start;
    i_timer_1ms     = tr.i_timer_1ms;
    o_sb_ready      = tr.o_sb_ready;
    wait_cycles     = tr.wait_cycles;
  endfunction

  virtual function string convert2string();
    if (operation == NONE)
      return $sformatf("MON | i_reset=%b i_sb_init_start=%b i_timer_1ms=%b o_sb_ready=%b",
                       i_reset, i_sb_init_start, i_timer_1ms, o_sb_ready);
    else
      return $sformatf("DRV | op=%s rst_cyc=%0d init_en=%0b timeout_cyc=%0d wait_cyc=%0d",
                       operation.name(), reset_cycles, init_start, timeout_cycles, wait_cycles);
  endfunction
endclass
