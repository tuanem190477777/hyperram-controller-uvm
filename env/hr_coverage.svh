// Functional coverage. Everything is taken from the monitors and the register mirror.
class hr_coverage extends uvm_component;

    `uvm_component_utils(hr_coverage)

    uvm_analysis_imp_apb #(apb_item, hr_coverage)     apb_imp;
    uvm_analysis_imp_axi #(axi_event, hr_coverage)    axi_imp;
    uvm_analysis_imp_hb #(hyperbus_txn, hr_coverage)  hb_imp;

    hr_env_cfg    cfg;
    hr_reg_block  regs;
    hr_scoreboard sb;

    protected axi_event    e;
    protected hyperbus_txn t;
    protected apb_item     a;
    protected bit          read;
    protected int          lanes_used;       // 0 none, 1 some, 2 all
    protected int          group;            // 0 no wrap, 1 matches blen, 2 another length
    protected bit          at_limit;         // the access ended at t_csm
    protected bit          merged;

    covergroup cg_request(int max_size);
        option.per_instance = 1;
        cp_dir:   coverpoint read { bins write = {0}; bins read = {1}; }
        cp_burst: coverpoint e.burst { bins fixed = {AXI_FIXED}; bins incr = {AXI_INCR}; bins wrap = {AXI_WRAP}; }
        cp_len:   coverpoint e.len {
            bins one = {0}; bins two = {1}; bins four = {3}; bins eight = {7}; bins sixteen = {15};
            bins middle = {[16:127]}; bins long = {[128:255]};
        }
        cp_size:  coverpoint e.size iff (e.burst != AXI_FIXED) {
            bins log2_bytes[] = {[0:max_size]};
        }
        cp_align: coverpoint (e.addr & ((32'd1 << e.size) - 1)) != 0 { bins aligned = {0}; bins unaligned = {1}; }
        cp_page:  coverpoint crosses_page() { bins inside_page = {0}; bins over_page = {1}; }
        cp_wrap:  coverpoint group { bins same = {1}; bins other = {2}; }
        x_burst:  cross cp_dir, cp_burst;
        x_size:   cross cp_dir, cp_size;
        x_align:  cross cp_dir, cp_align;
        x_page:   cross cp_dir, cp_page;
        x_wrap:   cross cp_dir, cp_wrap;
    endgroup

    covergroup cg_strobe;
        option.per_instance = 1;
        cp_strobe: coverpoint lanes_used { bins none = {0}; bins some = {1}; bins all = {2}; }
    endgroup

    covergroup cg_response;
        option.per_instance = 1;
        cp_dir:  coverpoint read { bins write = {0}; bins read = {1}; }
        cp_resp: coverpoint e.resp { bins okay = {RESP_OKAY}; bins slverr = {RESP_SLVERR}; bins decerr = {RESP_DECERR}; }
        x_resp:  cross cp_dir, cp_resp;
    endgroup

    covergroup cg_wait;
        option.per_instance = 1;
        cp_channel: coverpoint e.channel { bins aw = {CH_AW}; bins w = {CH_W}; bins b = {CH_B}; bins ar = {CH_AR}; bins r = {CH_R}; }
        cp_wait:    coverpoint e.waits { bins none = {0}; bins short_wait = {[1:4]}; bins long_wait = {[5:$]}; }
        x_wait:     cross cp_channel, cp_wait;
    endgroup

    covergroup cg_open;
        option.per_instance = 1;
        cp_reads:  coverpoint sb.open_reads()  { bins n[] = {[0:4]}; }
        cp_writes: coverpoint sb.open_writes() { bins n[] = {[0:4]}; }
        cp_hazard: coverpoint sb.overlaps_write(e) iff (read) { bins no = {0}; bins yes = {1}; }
    endgroup

    covergroup cg_access;
        option.per_instance = 1;
        cp_dir:     coverpoint t.read { bins write = {0}; bins read = {1}; }
        cp_space:   coverpoint t.register { bins memory = {0}; bins register = {1}; }
        cp_wrapped: coverpoint t.linear iff (!t.register) { bins wrapped = {0}; bins linear = {1}; }
        cp_twice:   coverpoint t.twice iff (!t.register) { bins once = {0}; bins twice = {1}; }
        cp_fixed:   coverpoint fixed_latency() iff (!t.register) { bins variable = {0}; bins fixed = {1}; }
        cp_units:   coverpoint t.units iff (!t.register) {
            bins one = {1}; bins few = {[2:8]}; bins many = {[9:64]}; bins long = {[65:$]}; }
        cp_end:     coverpoint at_limit iff (!t.register) { bins complete = {0}; bins limit = {1}; }
        cp_merged:  coverpoint merged iff (!t.register) { bins no = {0}; bins yes = {1}; }
        cp_latency: coverpoint regs.dev[t.cs].cfg.init_lat.get_mirrored_value() { bins n[] = {[3:8]}; }
        x_space:    cross cp_dir, cp_space;
        x_wrapped:  cross cp_dir, cp_wrapped;
        x_end:      cross cp_dir, cp_end;
        x_merged:   cross cp_dir, cp_merged;
        x_latency:  cross cp_twice, cp_fixed {
            ignore_bins never = binsof(cp_twice.once) && binsof(cp_fixed.fixed); }
        x_lat_dir:  cross cp_dir, cp_latency;
    endgroup

    covergroup cg_select(int num_cs);
        option.per_instance = 1;
        cp_cs: coverpoint t.cs { bins cs[] = {[0:num_cs - 1]}; }
    endgroup

    covergroup cg_setup;
        option.per_instance = 1;
        cp_div:    coverpoint regs.clk.ck_div.get_mirrored_value() { bins d2 = {2}; bins d4 = {4}; bins d6 = {6}; bins more = {[8:$]}; }
        cp_phase:  coverpoint regs.clk.ck_phase.get_mirrored_value() { bins b[] = {0, 1}; }
        cp_diff:   coverpoint regs.clk.ck_diff.get_mirrored_value() { bins b[] = {0, 1}; }
        cp_posted: coverpoint regs.ctrl.wr_posted.get_mirrored_value() { bins b[] = {0, 1}; }
        cp_arb:    coverpoint regs.ctrl.arb_mode.get_mirrored_value() { bins b[] = {0, 1, 2}; }
        cp_merge:  coverpoint regs.ctrl.merge_en.get_mirrored_value() { bins b[] = {0, 1}; }
        cp_blen:   coverpoint regs.dev[0].cfg.blen.get_mirrored_value() { bins b[] = {[0:3]}; }
        cp_hybrid: coverpoint regs.dev[0].cfg.hybrid.get_mirrored_value() { bins b[] = {0, 1}; }
        cp_tap:    coverpoint regs.dev[0].rcap.tap.get_mirrored_value() { bins zero = {0}; bins low = {[1:7]}; bins high = {[8:15]}; }
        cp_css:    coverpoint regs.dev[0].tmin.t_css.get_mirrored_value() { bins b[] = {[0:3]}; }
        x_phase:   cross cp_div, cp_phase;
        x_arb:     cross cp_arb, cp_merge;
    endgroup

    covergroup cg_register;
        option.per_instance = 1;
        cp_addr:  coverpoint a.addr iff (!a.slverr) {
            bins common[] = {[16'h000:16'h04C]} with (item % 4 == 0);
            bins dev0[]   = {[16'h100:16'h124]} with (item % 4 == 0);
            bins dev1[]   = {[16'h200:16'h224]} with (item % 4 == 0);
        }
        cp_dir:   coverpoint a.write { bins read = {0}; bins write = {1}; }
        cp_error: coverpoint error_kind() iff (a.slverr) {
            bins no_register = {0}; bins not_aligned = {1}; bins part_write = {2}; }
        x_access: cross cp_addr, cp_dir;
    endgroup

    covergroup cg_event with function sample(int number, bit masked);
        option.per_instance = 1;
        cp_event:  coverpoint number { bins b[] = {[0:10]}; }
        cp_masked: coverpoint masked { bins no = {0}; bins yes = {1}; }
        x_event:   cross cp_event, cp_masked;
    endgroup

    covergroup cg_timeout with function sample(bit automatic_restart, bit register, bit started);
        option.per_instance = 1;
        cp_action: coverpoint automatic_restart { bins hold = {0}; bins restart = {1}; }
        cp_where:  coverpoint {started, register} { bins memory_read = {2'b10}; bins register_read = {2'b11}; bins start_up = {2'b01}; }
        x_timeout: cross cp_action, cp_where;
    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        if (!uvm_config_db #(hr_env_cfg)::get(this, "", "env_cfg", cfg))
            `uvm_fatal("COV", "configuration not set")
        apb_imp     = new("apb_imp", this);
        axi_imp     = new("axi_imp", this);
        hb_imp      = new("hb_imp", this);
        cg_request  = new($clog2(cfg.axi_bytes));
        cg_strobe   = new();
        cg_response = new();
        cg_wait     = new();
        cg_open     = new();
        cg_access   = new();
        cg_select   = new(cfg.num_cs);
        cg_setup    = new();
        cg_register = new();
        cg_event    = new();
        cg_timeout  = new();
    endfunction

    function bit crosses_page();
        bit [31:0] first = (e.addr >> e.size) << e.size;
        bit [31:0] last  = first + ((e.len + 1) << e.size) - 1;
        return e.burst == AXI_INCR && first / cfg.page_bytes != last / cfg.page_bytes;
    endfunction

    function bit fixed_latency();
        return regs.dev[t.cs].cfg.fixed_lat.get_mirrored_value();
    endfunction

    function int error_kind();
        if (a.addr[1:0] != 0)
            return 1;
        return (a.write && a.strb != 4'hF &&
                (a.addr <= 16'h04C || a.addr inside {[16'h100:16'h124], [16'h200:16'h224]})) ? 2 : 0;
    endfunction

    virtual function void write_axi(axi_event e);
        this.e = e;
        cg_wait.sample();
        case (e.channel)
            CH_AW, CH_AR: begin
                read  = (e.channel == CH_AR);
                group = 0;
                if (e.burst == AXI_WRAP && e.addr < cfg.aperture())
                    group = ((e.len + 1) << e.size) ==
                            wrap_bytes_of(regs.dev[e.addr / cfg.mem_bytes].cfg.blen.get_mirrored_value(), cfg.dq_w) ? 1 : 2;
                cg_request.sample();
                cg_open.sample();
                cg_setup.sample();
            end
            CH_W: begin
                lanes_used = (e.strb == 0) ? 0 : ($countones(e.strb) == cfg.axi_bytes) ? 2 : 1;
                cg_strobe.sample();
            end
            CH_B: begin
                read = 1'b0;
                cg_response.sample();
            end
            CH_R: begin
                read = 1'b1;
                if (e.last)
                    cg_response.sample();
            end
        endcase
    endfunction

    virtual function void write_hb(hyperbus_txn t);
        int limit;
        if (t.kind != HB_ACCESS || t.units == 0)
            return;
        this.t   = t;
        limit    = regs.dev[t.cs].tcsm.t_csm.get_mirrored_value();
        at_limit = (t.end_time - t.start_time) >
                   (limit - 3) * regs.clk.ck_div.get_mirrored_value() * cfg.core_period;
        merged   = t.linear && t.units * cfg.unit_bytes() > cfg.segment_bytes;
        cg_access.sample();
        cg_select.sample();
    endfunction

    virtual function void write_apb(apb_item t);
        a = t;
        cg_register.sample();
        // A read of the raw events: which ones happened, with and without their enable
        if (!t.write && !t.slverr && t.addr == 16'h0024)
            for (int i = 0; i <= 10; i++)
                if (t.data[i])
                    cg_event.sample(i, regs.irq_en.get_mirrored_value() >> i);
    endfunction

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("COV", $sformatf({"request %.1f, strobe %.1f, response %.1f, wait %.1f, open %.1f, access %.1f, ",
                                    "select %.1f, setup %.1f, register %.1f, event %.1f, timeout %.1f"},
            cg_request.get_inst_coverage(), cg_strobe.get_inst_coverage(), cg_response.get_inst_coverage(),
            cg_wait.get_inst_coverage(), cg_open.get_inst_coverage(), cg_access.get_inst_coverage(),
            cg_select.get_inst_coverage(), cg_setup.get_inst_coverage(), cg_register.get_inst_coverage(),
            cg_event.get_inst_coverage(), cg_timeout.get_inst_coverage()), UVM_NONE)
    endfunction

endclass
