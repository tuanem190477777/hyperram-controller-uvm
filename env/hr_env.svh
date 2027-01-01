class hr_env extends uvm_env;

    `uvm_component_utils(hr_env)

    apb_agent                     apb;
    axi_agent                     axi;
    hyperram_agent                hram;
    hr_reg_block                  regs;
    hr_reg_adapter                adapter;
    uvm_reg_predictor #(apb_item) predictor;
    hr_scoreboard                 scoreboard;
    hr_timing_checker             timing;
    hr_coverage                   coverage;
    hr_vsequencer                 vsequencer;
    hr_env_cfg                    cfg;
    axi_cfg                       axi_c;
    hyperram_cfg                  dev_c[2];

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(hr_env_cfg)::get(this, "", "env_cfg", cfg))
            `uvm_fatal("ENV", "configuration not set")

        axi_c           = axi_cfg::type_id::create("axi_c");
        axi_c.bus_bytes = cfg.axi_bytes;
        uvm_config_db #(axi_cfg)::set(this, "axi.*", "cfg", axi_c);
        uvm_config_db #(int)::set(this, "hram", "num_cs", cfg.num_cs);
        uvm_config_db #(int)::set(this, "hram.monitor", "dq_w", cfg.dq_w);
        foreach (dev_c[i]) begin
            dev_c[i]           = hyperram_cfg::type_id::create($sformatf("dev_c%0d", i));
            dev_c[i].cs        = i;
            dev_c[i].dq_w      = cfg.dq_w;
            dev_c[i].mem_bytes = cfg.mem_bytes;
            dev_c[i].id0       = (i == 0) ? 16'h0C81 : 16'h0C86;
            uvm_config_db #(hyperram_cfg)::set(this, $sformatf("hram.device%0d", i), "cfg", dev_c[i]);
        end

        apb        = apb_agent::type_id::create("apb", this);
        axi        = axi_agent::type_id::create("axi", this);
        hram       = hyperram_agent::type_id::create("hram", this);
        adapter    = hr_reg_adapter::type_id::create("adapter");
        predictor  = uvm_reg_predictor #(apb_item)::type_id::create("predictor", this);
        scoreboard = hr_scoreboard::type_id::create("scoreboard", this);
        timing     = hr_timing_checker::type_id::create("timing", this);
        coverage   = hr_coverage::type_id::create("coverage", this);
        vsequencer = hr_vsequencer::type_id::create("vsequencer", this);

        regs         = hr_reg_block::type_id::create("regs");
        regs.axi_w64 = (cfg.axi_bytes == 8);
        regs.mem_x16 = (cfg.dq_w == 16);
        regs.num_cs  = cfg.num_cs;
        regs.build();
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        // The mirror follows the bus monitor, not the driver
        regs.default_map.set_sequencer(apb.sequencer, adapter);
        regs.default_map.set_auto_predict(0);
        predictor.map     = regs.default_map;
        predictor.adapter = adapter;
        apb.monitor.ap.connect(predictor.bus_in);

        apb.monitor.ap.connect(timing.apb_imp);
        apb.monitor.ap.connect(coverage.apb_imp);
        // The timing checker sees an access before the scoreboard
        hram.monitor.ap.connect(timing.hb_imp);
        hram.monitor.ap.connect(scoreboard.hb_imp);
        hram.monitor.ap.connect(coverage.hb_imp);
        hram.monitor.ap.connect(vsequencer.hb_imp);
        axi.monitor.ap.connect(timing.axi_imp);
        axi.monitor.ap.connect(coverage.axi_imp);
        axi.monitor.ap.connect(scoreboard.axi_imp);

        scoreboard.regs   = regs;
        scoreboard.device = hram.device;
        timing.regs       = regs;
        coverage.regs     = regs;
        coverage.sb       = scoreboard;

        vsequencer.apb_sqr    = apb.sequencer;
        vsequencer.axi_sqr    = axi.sequencer;
        vsequencer.axi_drv    = axi.driver;
        vsequencer.axi        = axi_c;
        vsequencer.dev_cfg    = dev_c;
        vsequencer.device     = hram.device;
        vsequencer.regs       = regs;
        vsequencer.cfg        = cfg;
        vsequencer.scoreboard = scoreboard;
        vsequencer.timing     = timing;
        vsequencer.coverage   = coverage;
    endfunction

endclass
