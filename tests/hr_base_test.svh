class hr_base_test extends uvm_test;

    `uvm_component_utils(hr_base_test)

    hr_env     env;
    hr_env_cfg cfg;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(hr_env_cfg)::get(this, "", "env_cfg", cfg))
            `uvm_fatal("TEST", "configuration not set")
        env = hr_env::type_id::create("env", this);
        uvm_root::get().set_timeout(100ms);
    endfunction

    virtual task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        run_sequences();
        #200ns;
        phase.drop_objection(this);
    endtask

    virtual task run_sequences();
    endtask

    task run_seq(hr_base_vseq seq);
        `uvm_info("TEST", {"start ", seq.get_type_name()}, UVM_LOW)
        seq.start(env.vsequencer);
    endtask

    virtual function void report_phase(uvm_phase phase);
        uvm_report_server server = uvm_report_server::get_server();
        bit ok = server.get_severity_count(UVM_ERROR) + server.get_severity_count(UVM_FATAL) == 0;
        super.report_phase(phase);
        `uvm_info("TEST", $sformatf("TEST %s (AXI %0d, DQ %0d, %0d chip select)", ok ? "PASSED" : "FAILED",
                                    8 * cfg.axi_bytes, cfg.dq_w, cfg.num_cs), UVM_NONE)
    endfunction

endclass
