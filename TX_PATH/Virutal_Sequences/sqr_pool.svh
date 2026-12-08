class sqr_pool #(type T=uvm_sequencer_base) extends uvm_pool #(string,T);

    typedef sqr_pool #(T) this_type;

    static protected this_type m_global_pool;
    // protected T pool[KEY];    // Inherited - this is the sqr_pool

    // Should the new-constructor be protected to make sqr_pool a singleton?
    protected function new (string name="");
        super.new(name);
    endfunction

    static function this_type get_global_pool ();
        if (m_global_pool==null)
        m_global_pool = new("pool");
        return m_global_pool;
    endfunction

    // KEY is the string type passed as a parameter to uvm_pool
    static function T get_global (KEY key);
        this_type gpool;
        gpool = get_global_pool();
        return gpool.get(key);
    endfunction

    virtual function T get (string key);
        if (pool.exists(key)) return pool[key];
        else begin
        //print();
        dump();
        `uvm_fatal("SQR_POOL",
            $sformatf("No pool entry exists for sqr name %s", key))
        end
    endfunction

    virtual function void add(string key, uvm_sequencer_base item);
        if(key != "") begin
        if(pool.exists(key))
            `uvm_fatal("SQR_POOL",
            $sformatf("Duplicate name_table entry: name %s", key))
        pool[key] = item;
        end
    endfunction

    virtual function void dump();
        $display("\n--- SEQUENCER POOL ENTRIES -------");
        foreach(pool[name]) begin
        uvm_sequencer_base sqr = pool[name];
        $write  ("%10s : ", name);
        $display("%s", sqr.get_full_name());
        end
        $display("--- END SEQUENCER POOL     -------\n");
    endfunction
endclass
