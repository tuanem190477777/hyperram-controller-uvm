// Compares the measured times and the start-up sequence with the programmed registers.
class hr_timing_checker extends uvm_component;

    `uvm_component_utils(hr_timing_checker)

    localparam realtime TOL = 0.05ns;

    uvm_analysis_imp_hb #(hyperbus_txn, hr_timing_checker)  hb_imp;
    uvm_analysis_imp_apb #(apb_item, hr_timing_checker)     apb_imp;
    uvm_analysis_imp_axi #(axi_event, hr_timing_checker)    axi_imp;

    hr_env_cfg           cfg;
    hr_reg_block         regs;
    virtual hyperbus_if  vif;
    bit                  started;      // the start-up commands are complete

    protected realtime enable_time, reset_low, reset_high;
    protected realtime last_end[2];
    protected int      step;           // start-up command that must come next
    protected bit      en;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        hb_imp  = new("hb_imp", this);
        apb_imp = new("apb_imp", this);
        axi_imp = new("axi_imp", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(hr_env_cfg)::get(this, "", "env_cfg", cfg))
            `uvm_fatal("TIME", "configuration not set")
        if (!uvm_config_db #(virtual hyperbus_if)::get(this, "", "hb_vif", vif))
            `uvm_fatal("TIME", "virtual interface not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        fork
            check_clock_pins();
            check_data_eye();
        join
    endtask

    // CK# is the complement of CK in differential mode and stays high otherwise
    task check_clock_pins();
        forever begin
            @(vif.ck_pin or vif.ck_pin_n);
            #100ps;
            if (vif.rst_n === 1'b1 &&
                vif.ck_pin_n !== (regs.clk.ck_diff.get_mirrored_value() ? ~vif.ck_pin : 1'b1))
                `uvm_error("TIME", "CK# does not match the clock mode")
        end
    endtask

    // Write data and mask change a quarter of a period away from the clock edges, or
    // together with them when ck_phase = 1
    task check_data_eye();
        realtime last_edge, last_change, distance;
        bit      centred;
        fork
            forever begin
                @(vif.ck_pin);
                last_edge = $realtime;
                centred   = !regs.clk.ck_phase.get_mirrored_value();
                if (vif.rst_n === 1'b1 && vif.ctl_dq_oe[0] && centred)
                    at_least("data setup", 4 * ($realtime - last_change), 1);
            end
            forever begin
                @(vif.ctl_dq or vif.ctl_rwds);
                last_change = $realtime;
                centred     = !regs.clk.ck_phase.get_mirrored_value();
                distance    = $realtime - last_edge;
                if (vif.rst_n === 1'b1 && vif.ctl_dq_oe[0] && centred)
                    at_least("data hold", 4 * distance, 1);
                else if (vif.rst_n === 1'b1 && vif.ctl_dq_oe[0] && !centred) begin
                    #100ps;
                    if ($realtime - last_edge > 200ps && vif.ck_pin === 1'b1)
                        `uvm_error("TIME", "data and clock do not change together")
                end
            end
        join
    endtask

    virtual function void write_apb(apb_item t);
        if (t.write && !t.slverr && t.addr == 16'h0000) begin
            if (t.data[0] && !en)
                enable_time = t.start_time;      // the write reaches the core after this
            en = t.data[0];
        end
    endfunction

    virtual function void write_axi(axi_event e);
        if (!started && e.channel inside {CH_AW, CH_AR} && $realtime - reset_low > clock())
            `uvm_error("TIME", {"AXI request accepted before the end of the start-up: ", e.convert2string()})
    endfunction

    virtual function void write_hb(hyperbus_txn t);
        case (t.kind)
            HB_RESET_LOW: begin
                reset_low = t.start_time;
                started   = 1'b0;
            end
            HB_RESET_HIGH: begin
                step       = 0;
                reset_high = t.start_time;
                at_least("t_rp", reset_high - (enable_time > reset_low ? enable_time : reset_low), max_of("t_rp"));
            end
            default:
                // Not the access that the reset ended
                if (reset_high >= reset_low && t.start_time >= reset_high)
                    check_access(t);
        endcase
    endfunction

    function realtime clock();
        return regs.clk.ck_div.get_mirrored_value() * cfg.core_period;
    endfunction

    function int max_of(string name);
        int value;
        max_of = 0;
        for (int i = 0; i < cfg.num_cs; i++) begin
            value = regs.dev[i].get_field_by_name(name).get_mirrored_value();
            if (value > max_of)
                max_of = value;
        end
    endfunction

    function void at_least(string name, realtime measured, int clocks);
        if (measured < clocks * clock() - TOL)
            `uvm_error("TIME", $sformatf("%s: %0t is less than %0d clocks", name, measured, clocks))
    endfunction

    function void check_access(hyperbus_txn t);
        hr_dev_block dev = regs.dev[t.cs];
        int          css = dev.tmin.t_css.get_mirrored_value();

        if (step == 0)
            at_least("start-up", t.start_time - reset_high, max_of("t_rh") + max_of("t_rph") + max_of("t_vcs"));
        else if (last_end[t.cs] > reset_high) begin
            at_least("t_cshi", t.start_time - last_end[t.cs], dev.tmin.t_cshi.get_mirrored_value());
            if (t.clocks >= 2)
                at_least("t_rwr", t.ca1_end - last_end[t.cs], dev.tmin.t_rwr.get_mirrored_value());
        end
        last_end[t.cs] = t.end_time;

        if (t.end_time - t.start_time > dev.tcsm.t_csm.get_mirrored_value() * clock() + TOL)
            `uvm_error("TIME", $sformatf("CS# is low for %0t: %s", t.end_time - t.start_time, t.convert2string()))
        if (t.clocks != 0)
            at_least("t_css", t.first_clock - t.start_time, css == 0 ? 1 : css);
        if (t.clocks > 1 && (t.period_min < clock() - TOL || t.period_max > clock() + TOL))
            `uvm_error("TIME", $sformatf("clock period %0t to %0t, expected %0t", t.period_min, t.period_max, clock()))
        if (t.register && t.clocks >= 3 && (!t.linear || t.units != 1))
            `uvm_error("TIME", {"wrong register access: ", t.convert2string()})
        if (t.read && vif.tap != dev.rcap.tap.get_mirrored_value())
            `uvm_error("TIME", $sformatf("delay line tap %0d, expected %0d", vif.tap, dev.rcap.tap.get_mirrored_value()))

        if (!started)
            check_start_up(t);
    endfunction

    function void check_start_up(hyperbus_txn t);
        bit ok;
        case (step % 3)
            0: ok = t.register && !t.read && t.word_addr == ADDR_CR0 && t.reg_data == cr0_value(step / 3);
            1: ok = t.register && !t.read && t.word_addr == ADDR_CR1 && t.reg_data == cr1_value(step / 3);
            2: ok = t.register && t.read && t.word_addr == ADDR_ID0;
        endcase
        if (!ok || t.cs != step / 3)
            `uvm_error("TIME", $sformatf("start-up step %0d: %s data=%04h", step, t.convert2string(), t.reg_data))
        step++;
        started = (step == 3 * cfg.num_cs);
    endfunction

    function bit [15:0] cr0_value(int cs);
        hr_dev_cfg_reg r = regs.dev[cs].cfg;
        bit [3:0] code;
        case (r.init_lat.get_mirrored_value())
            3:       code = 4'hE;
            4:       code = 4'hF;
            5:       code = 4'h0;
            6:       code = 4'h1;
            7:       code = 4'h2;
            default: code = 4'h3;
        endcase
        return {1'b1, 3'(r.drive.get_mirrored_value()), 4'hF, code, 1'(r.fixed_lat.get_mirrored_value()),
                1'(r.hybrid.get_mirrored_value()), 2'(r.blen.get_mirrored_value())};
    endfunction

    function bit [15:0] cr1_value(int cs);
        return {9'h1FF, 1'(!regs.clk.ck_diff.get_mirrored_value()), 1'b0,
                3'(regs.dev[cs].cfg.pasr.get_mirrored_value()), 2'b00};
    endfunction

endclass
