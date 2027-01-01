class hr_vsequencer extends uvm_sequencer #(uvm_sequence_item);

    `uvm_component_utils(hr_vsequencer)

    uvm_analysis_imp_hb #(hyperbus_txn, hr_vsequencer) hb_imp;

    uvm_sequencer #(apb_item) apb_sqr;
    uvm_sequencer #(axi_item) axi_sqr;
    axi_driver                axi_drv;
    axi_cfg                   axi;
    hyperram_cfg              dev_cfg[2];
    hyperram_device           device[];
    hr_reg_block              regs;
    hr_env_cfg                cfg;
    hr_scoreboard             scoreboard;
    hr_timing_checker         timing;
    hr_coverage               coverage;
    virtual ctrl_if           ctrl;
    virtual hyperbus_if       hb;

    hyperbus_txn              log[$];   // bus accesses since the last clear

    function new(string name, uvm_component parent);
        super.new(name, parent);
        hb_imp = new("hb_imp", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual ctrl_if)::get(this, "", "ctrl_vif", ctrl) ||
            !uvm_config_db #(virtual hyperbus_if)::get(this, "", "hb_vif", hb))
            `uvm_fatal("VSQR", "virtual interface not set")
    endfunction

    virtual function void write_hb(hyperbus_txn t);
        if (t.kind == HB_ACCESS)
            log.push_back(t);
    endfunction

endclass
