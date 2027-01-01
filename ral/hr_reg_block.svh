// Registers of one chip select
class hr_dev_block extends uvm_reg_block;

    `uvm_object_utils(hr_dev_block)

    rand hr_dev_cfg_reg cfg;
    rand hr_dev_trst_reg trst;
    rand hr_dev_trph_reg trph;
    rand hr_dev_tvcs_reg tvcs;
    rand hr_dev_tmin_reg tmin;
    rand hr_dev_tcsm_reg tcsm;
    rand hr_dev_rcap_reg rcap;
    rand hr_dev_id_reg id_chk;
    rand hr_dev_tmo_reg tmo;
    rand hr_dev_idr_reg idr;

    function new(string name = "hr_dev_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("default_map", 'h0, 4, UVM_LITTLE_ENDIAN);

        cfg = hr_dev_cfg_reg::type_id::create("cfg");
        cfg.configure(this);
        cfg.build();
        default_map.add_reg(cfg, 'h00, "RW");

        trst = hr_dev_trst_reg::type_id::create("trst");
        trst.configure(this);
        trst.build();
        default_map.add_reg(trst, 'h04, "RW");

        trph = hr_dev_trph_reg::type_id::create("trph");
        trph.configure(this);
        trph.build();
        default_map.add_reg(trph, 'h08, "RW");

        tvcs = hr_dev_tvcs_reg::type_id::create("tvcs");
        tvcs.configure(this);
        tvcs.build();
        default_map.add_reg(tvcs, 'h0C, "RW");

        tmin = hr_dev_tmin_reg::type_id::create("tmin");
        tmin.configure(this);
        tmin.build();
        default_map.add_reg(tmin, 'h10, "RW");

        tcsm = hr_dev_tcsm_reg::type_id::create("tcsm");
        tcsm.configure(this);
        tcsm.build();
        default_map.add_reg(tcsm, 'h14, "RW");

        rcap = hr_dev_rcap_reg::type_id::create("rcap");
        rcap.configure(this);
        rcap.build();
        default_map.add_reg(rcap, 'h18, "RW");

        id_chk = hr_dev_id_reg::type_id::create("id_chk");
        id_chk.configure(this);
        id_chk.build();
        default_map.add_reg(id_chk, 'h1C, "RW");

        tmo = hr_dev_tmo_reg::type_id::create("tmo");
        tmo.configure(this);
        tmo.build();
        default_map.add_reg(tmo, 'h20, "RW");

        idr = hr_dev_idr_reg::type_id::create("idr");
        idr.configure(this);
        idr.build();
        default_map.add_reg(idr, 'h24, "RO");
    endfunction

endclass

class hr_reg_block extends uvm_reg_block;

    `uvm_object_utils(hr_reg_block)

    rand hr_ctrl_reg ctrl;
    rand hr_sts_reg sts;
    rand hr_cap_reg cap;
    rand hr_size_reg size;
    rand hr_clk_reg clk;
    rand hr_cmd_reg cmd;
    rand hr_cmd_addr_reg cmd_addr;
    rand hr_cmd_wdata_reg cmd_wdata;
    rand hr_cmd_rdata_reg cmd_rdata;
    rand hr_irq_raw_reg irq_raw;
    rand hr_irq_en_reg irq_en;
    rand hr_irq_sts_reg irq_sts;
    rand hr_irq_inj_reg irq_inj;
    rand hr_err_cnt_reg err_cnt;
    rand hr_err_ra_reg err_ra;
    rand hr_err_ri_reg err_ri;
    rand hr_err_wa_reg err_wa;
    rand hr_err_wi_reg err_wi;
    rand hr_tmo_log_reg tmo_log;
    rand hr_tmo_addr_reg tmo_addr;
    rand hr_dev_block dev[2];

    // Parameters of the design, set before build
    bit axi_w64;
    bit mem_x16;
    int num_cs = 1;

    function new(string name = "hr_reg_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("default_map", 'h0, 4, UVM_LITTLE_ENDIAN);

        ctrl = hr_ctrl_reg::type_id::create("ctrl");
        ctrl.configure(this);
        ctrl.build();
        default_map.add_reg(ctrl, 'h00, "RW");

        sts = hr_sts_reg::type_id::create("sts");
        sts.configure(this);
        sts.build();
        default_map.add_reg(sts, 'h04, "RO");

        cap = hr_cap_reg::type_id::create("cap");
        cap.configure(this);
        cap.build();
        default_map.add_reg(cap, 'h08, "RO");

        size = hr_size_reg::type_id::create("size");
        size.configure(this);
        size.build();
        default_map.add_reg(size, 'h0C, "RO");

        clk = hr_clk_reg::type_id::create("clk");
        clk.configure(this);
        clk.build();
        default_map.add_reg(clk, 'h10, "RW");

        cmd = hr_cmd_reg::type_id::create("cmd");
        cmd.configure(this);
        cmd.build();
        default_map.add_reg(cmd, 'h14, "RW");

        cmd_addr = hr_cmd_addr_reg::type_id::create("cmd_addr");
        cmd_addr.configure(this);
        cmd_addr.build();
        default_map.add_reg(cmd_addr, 'h18, "RW");

        cmd_wdata = hr_cmd_wdata_reg::type_id::create("cmd_wdata");
        cmd_wdata.configure(this);
        cmd_wdata.build();
        default_map.add_reg(cmd_wdata, 'h1C, "RW");

        cmd_rdata = hr_cmd_rdata_reg::type_id::create("cmd_rdata");
        cmd_rdata.configure(this);
        cmd_rdata.build();
        default_map.add_reg(cmd_rdata, 'h20, "RW");

        irq_raw = hr_irq_raw_reg::type_id::create("irq_raw");
        irq_raw.configure(this);
        irq_raw.build();
        default_map.add_reg(irq_raw, 'h24, "RW");

        irq_en = hr_irq_en_reg::type_id::create("irq_en");
        irq_en.configure(this);
        irq_en.build();
        default_map.add_reg(irq_en, 'h28, "RW");

        irq_sts = hr_irq_sts_reg::type_id::create("irq_sts");
        irq_sts.configure(this);
        irq_sts.build();
        default_map.add_reg(irq_sts, 'h2C, "RO");

        irq_inj = hr_irq_inj_reg::type_id::create("irq_inj");
        irq_inj.configure(this);
        irq_inj.build();
        default_map.add_reg(irq_inj, 'h30, "RW");

        err_cnt = hr_err_cnt_reg::type_id::create("err_cnt");
        err_cnt.configure(this);
        err_cnt.build();
        default_map.add_reg(err_cnt, 'h34, "RO");

        err_ra = hr_err_ra_reg::type_id::create("err_ra");
        err_ra.configure(this);
        err_ra.build();
        default_map.add_reg(err_ra, 'h38, "RO");

        err_ri = hr_err_ri_reg::type_id::create("err_ri");
        err_ri.configure(this);
        err_ri.build();
        default_map.add_reg(err_ri, 'h3C, "RO");

        err_wa = hr_err_wa_reg::type_id::create("err_wa");
        err_wa.configure(this);
        err_wa.build();
        default_map.add_reg(err_wa, 'h40, "RO");

        err_wi = hr_err_wi_reg::type_id::create("err_wi");
        err_wi.configure(this);
        err_wi.build();
        default_map.add_reg(err_wi, 'h44, "RO");

        tmo_log = hr_tmo_log_reg::type_id::create("tmo_log");
        tmo_log.configure(this);
        tmo_log.build();
        default_map.add_reg(tmo_log, 'h48, "RW");

        tmo_addr = hr_tmo_addr_reg::type_id::create("tmo_addr");
        tmo_addr.configure(this);
        tmo_addr.build();
        default_map.add_reg(tmo_addr, 'h4C, "RO");

        cap.axi_w64.set_reset(axi_w64);
        cap.mem_x16.set_reset(mem_x16);
        cap.num_cs.set_reset(num_cs);

        foreach (dev[i]) begin
            dev[i] = hr_dev_block::type_id::create($sformatf("dev%0d", i));
            dev[i].configure(this);
            dev[i].build();
            default_map.add_submap(dev[i].default_map, 'h100 * (i + 1));
        end

        lock_model();
        reset();
    endfunction

endclass
