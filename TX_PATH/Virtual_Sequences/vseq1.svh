class vseq1 extends vseq_base;
    `uvm_object_utils(vseq1)

    function new(string name = "vseq1");
        super.new(name);
    endfunction //new()

    task body();
        /////////////////////////////
        // Create the sequences here
        // a_seq  a = a_seq::type_id::create("a");
        // b_seq  b = b_seq::type_id::create("b");
        ////////////////////////////


        set_sqr_handles();

        // Start sequences here
        // Example
        
        // a.start(A1); 
        // fork 
        //     b.start(B); 
        //     a2.start(A2); 
        // join 
        // a.start(A1); 
    endtask
endclass //vseq1 extends vseq_base