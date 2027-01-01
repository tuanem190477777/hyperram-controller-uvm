// One test for each sequence, and one that runs them all

class hr_reg_test extends hr_base_test;

    `uvm_component_utils(hr_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_reg_vseq seq = hr_reg_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_init_test extends hr_base_test;

    `uvm_component_utils(hr_init_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_init_vseq seq = hr_init_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_access_test extends hr_base_test;

    `uvm_component_utils(hr_access_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_access_vseq seq = hr_access_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_error_test extends hr_base_test;

    `uvm_component_utils(hr_error_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_error_vseq seq = hr_error_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_order_test extends hr_base_test;

    `uvm_component_utils(hr_order_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_order_vseq seq = hr_order_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_cmd_test extends hr_base_test;

    `uvm_component_utils(hr_cmd_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_cmd_vseq seq = hr_cmd_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_timeout_test extends hr_base_test;

    `uvm_component_utils(hr_timeout_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_timeout_vseq seq = hr_timeout_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_reset_test extends hr_base_test;

    `uvm_component_utils(hr_reset_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_reset_vseq seq = hr_reset_vseq::type_id::create("seq");
        run_seq(seq);
    endtask

endclass

class hr_random_test extends hr_base_test;

    `uvm_component_utils(hr_random_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        hr_random_vseq seq = hr_random_vseq::type_id::create("seq");
        void'($value$plusargs("ROUNDS=%d", seq.rounds));
        void'($value$plusargs("ITEMS=%d", seq.items));
        run_seq(seq);
    endtask

endclass

class hr_full_test extends hr_base_test;

    `uvm_component_utils(hr_full_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_seq(hr_reg_vseq::type_id::create("reg_seq"));
        run_seq(hr_init_vseq::type_id::create("init_seq"));
        run_seq(hr_access_vseq::type_id::create("access_seq"));
        run_seq(hr_error_vseq::type_id::create("error_seq"));
        run_seq(hr_order_vseq::type_id::create("order_seq"));
        run_seq(hr_cmd_vseq::type_id::create("cmd_seq"));
        run_seq(hr_timeout_vseq::type_id::create("timeout_seq"));
        run_seq(hr_reset_vseq::type_id::create("reset_seq"));
        run_seq(hr_random_vseq::type_id::create("random_seq"));
    endtask

endclass
