class test_base extends uvm_test;
    `uvm_component_utils(test_base)

    uvm_factory factory=uvm_factory::get();
    env e;

    typedef sqr_pool #(uvm_sequencer_base) sqr_pool_type;
    sqr_pool_type sqrs = sqr_pool_type::get_global_pool();

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        e = env::type_id::create("e", this);
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        `uvm_info("TB", "test_base: end_of_elaboration", UVM_FULL)
    endfunction

    function void start_of_simulation_phase(uvm_phase phase);
        super.start_of_simulation_phase(phase);
        if (uvm_report_enabled(UVM_HIGH)) begin
        this.print();
        factory.print();
        sqrs.dump();
        end
        `uvm_info("TB", "test_base: start_of_simulation", UVM_FULL)
    endfunction

    function void final_phase(uvm_phase phase); 
        if (uvm_report_enabled(UVM_HIGH)) sqrs.dump(); 
    endfunction 
endclass