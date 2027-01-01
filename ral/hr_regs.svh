// Registers of the HyperRAM controller, one class for each register.

class hr_ctrl_reg extends uvm_reg;

    `uvm_object_utils(hr_ctrl_reg)

    rand uvm_reg_field en;
    rand uvm_reg_field wr_posted;
    rand uvm_reg_field arb_mode;
    rand uvm_reg_field merge_en;
    rand uvm_reg_field tmo_act;
    rand uvm_reg_field resume;

    function new(string name = "hr_ctrl_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        en        = uvm_reg_field::type_id::create("en");
        en.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
        wr_posted = uvm_reg_field::type_id::create("wr_posted");
        wr_posted.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        arb_mode  = uvm_reg_field::type_id::create("arb_mode");
        arb_mode.configure(this, 2, 2, "RW", 0, 2'h0, 1, 1, 0);
        merge_en  = uvm_reg_field::type_id::create("merge_en");
        merge_en.configure(this, 1, 4, "RW", 0, 1'h1, 1, 1, 0);
        tmo_act   = uvm_reg_field::type_id::create("tmo_act");
        tmo_act.configure(this, 1, 5, "RW", 0, 1'h0, 1, 1, 0);
        resume    = uvm_reg_field::type_id::create("resume");
        resume.configure(this, 1, 6, "RW", 1, 1'h0, 1, 1, 0);
        resume.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_sts_reg extends uvm_reg;

    `uvm_object_utils(hr_sts_reg)

    rand uvm_reg_field init_busy;
    rand uvm_reg_field init_done;
    rand uvm_reg_field idle;
    rand uvm_reg_field cfg_valid;
    rand uvm_reg_field pwr_good;
    rand uvm_reg_field memrst_n;
    rand uvm_reg_field rd_out;
    rand uvm_reg_field wr_out;
    rand uvm_reg_field cmd_busy;
    rand uvm_reg_field hold;

    function new(string name = "hr_sts_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        init_busy = uvm_reg_field::type_id::create("init_busy");
        init_busy.configure(this, 1, 0, "RO", 1, 1'h0, 1, 0, 0);
        init_busy.set_compare(UVM_CHECK);
        init_done = uvm_reg_field::type_id::create("init_done");
        init_done.configure(this, 1, 1, "RO", 1, 1'h0, 1, 0, 0);
        init_done.set_compare(UVM_CHECK);
        idle      = uvm_reg_field::type_id::create("idle");
        idle.configure(this, 1, 2, "RO", 1, 1'h0, 1, 0, 0);
        idle.set_compare(UVM_CHECK);
        cfg_valid = uvm_reg_field::type_id::create("cfg_valid");
        cfg_valid.configure(this, 1, 3, "RO", 1, 1'h1, 1, 0, 0);
        cfg_valid.set_compare(UVM_CHECK);
        pwr_good  = uvm_reg_field::type_id::create("pwr_good");
        pwr_good.configure(this, 1, 5, "RO", 1, 1'h1, 1, 0, 0);
        pwr_good.set_compare(UVM_CHECK);
        memrst_n  = uvm_reg_field::type_id::create("memrst_n");
        memrst_n.configure(this, 1, 6, "RO", 1, 1'h0, 1, 0, 0);
        memrst_n.set_compare(UVM_CHECK);
        rd_out    = uvm_reg_field::type_id::create("rd_out");
        rd_out.configure(this, 3, 7, "RO", 1, 3'h0, 1, 0, 0);
        rd_out.set_compare(UVM_CHECK);
        wr_out    = uvm_reg_field::type_id::create("wr_out");
        wr_out.configure(this, 3, 10, "RO", 1, 3'h0, 1, 0, 0);
        wr_out.set_compare(UVM_CHECK);
        cmd_busy  = uvm_reg_field::type_id::create("cmd_busy");
        cmd_busy.configure(this, 1, 13, "RO", 1, 1'h0, 1, 0, 0);
        cmd_busy.set_compare(UVM_CHECK);
        hold      = uvm_reg_field::type_id::create("hold");
        hold.configure(this, 1, 14, "RO", 1, 1'h0, 1, 0, 0);
        hold.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_cap_reg extends uvm_reg;

    `uvm_object_utils(hr_cap_reg)

    rand uvm_reg_field axi_w64;
    rand uvm_reg_field mem_x16;
    rand uvm_reg_field num_cs;
    rand uvm_reg_field dly_w;

    function new(string name = "hr_cap_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        axi_w64 = uvm_reg_field::type_id::create("axi_w64");
        axi_w64.configure(this, 1, 0, "RO", 0, 1'h0, 1, 0, 0);
        mem_x16 = uvm_reg_field::type_id::create("mem_x16");
        mem_x16.configure(this, 1, 1, "RO", 0, 1'h0, 1, 0, 0);
        num_cs  = uvm_reg_field::type_id::create("num_cs");
        num_cs.configure(this, 2, 2, "RO", 0, 2'h1, 1, 0, 0);
        dly_w   = uvm_reg_field::type_id::create("dly_w");
        dly_w.configure(this, 4, 4, "RO", 0, 4'h4, 1, 0, 0);
    endfunction

endclass

class hr_size_reg extends uvm_reg;

    `uvm_object_utils(hr_size_reg)

    rand uvm_reg_field bytes;

    function new(string name = "hr_size_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        bytes = uvm_reg_field::type_id::create("bytes");
        bytes.configure(this, 32, 0, "RO", 0, 32'h2000000, 1, 0, 0);
    endfunction

endclass

class hr_clk_reg extends uvm_reg;

    `uvm_object_utils(hr_clk_reg)

    rand uvm_reg_field ck_div;
    rand uvm_reg_field ck_diff;
    rand uvm_reg_field ck_phase;

    function new(string name = "hr_clk_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        ck_div   = uvm_reg_field::type_id::create("ck_div");
        ck_div.configure(this, 8, 0, "RW", 0, 8'h2, 1, 1, 0);
        ck_diff  = uvm_reg_field::type_id::create("ck_diff");
        ck_diff.configure(this, 1, 8, "RW", 0, 1'h0, 1, 1, 0);
        ck_phase = uvm_reg_field::type_id::create("ck_phase");
        ck_phase.configure(this, 1, 9, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class hr_cmd_reg extends uvm_reg;

    `uvm_object_utils(hr_cmd_reg)

    rand uvm_reg_field go;
    rand uvm_reg_field wr;
    rand uvm_reg_field cs;

    function new(string name = "hr_cmd_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        go = uvm_reg_field::type_id::create("go");
        go.configure(this, 1, 0, "RW", 1, 1'h0, 1, 1, 0);
        go.set_compare(UVM_CHECK);
        wr = uvm_reg_field::type_id::create("wr");
        wr.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        cs = uvm_reg_field::type_id::create("cs");
        cs.configure(this, 1, 2, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class hr_cmd_addr_reg extends uvm_reg;

    `uvm_object_utils(hr_cmd_addr_reg)

    rand uvm_reg_field addr;

    function new(string name = "hr_cmd_addr_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        addr = uvm_reg_field::type_id::create("addr");
        addr.configure(this, 32, 0, "RW", 0, 32'h0, 1, 1, 0);
    endfunction

endclass

class hr_cmd_wdata_reg extends uvm_reg;

    `uvm_object_utils(hr_cmd_wdata_reg)

    rand uvm_reg_field wdata;

    function new(string name = "hr_cmd_wdata_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        wdata = uvm_reg_field::type_id::create("wdata");
        wdata.configure(this, 16, 0, "RW", 0, 16'h0, 1, 1, 0);
    endfunction

endclass

class hr_cmd_rdata_reg extends uvm_reg;

    `uvm_object_utils(hr_cmd_rdata_reg)

    rand uvm_reg_field rdata;
    rand uvm_reg_field done;
    rand uvm_reg_field err;

    function new(string name = "hr_cmd_rdata_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rdata = uvm_reg_field::type_id::create("rdata");
        rdata.configure(this, 16, 0, "RO", 1, 16'h0, 1, 0, 0);
        rdata.set_compare(UVM_CHECK);
        done  = uvm_reg_field::type_id::create("done");
        done.configure(this, 1, 16, "W1C", 1, 1'h0, 1, 1, 0);
        done.set_compare(UVM_CHECK);
        err   = uvm_reg_field::type_id::create("err");
        err.configure(this, 1, 17, "W1C", 1, 1'h0, 1, 1, 0);
        err.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_irq_raw_reg extends uvm_reg;

    `uvm_object_utils(hr_irq_raw_reg)

    rand uvm_reg_field init_ok;
    rand uvm_reg_field cfg_err;
    rand uvm_reg_field decerr;
    rand uvm_reg_field slverr;
    rand uvm_reg_field pwr_lost;
    rand uvm_reg_field id_mis;
    rand uvm_reg_field lat_mis;
    rand uvm_reg_field cmd_done;
    rand uvm_reg_field tmo;
    rand uvm_reg_field cap_ovr;
    rand uvm_reg_field wr_lost;

    function new(string name = "hr_irq_raw_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        init_ok  = uvm_reg_field::type_id::create("init_ok");
        init_ok.configure(this, 1, 0, "W1C", 1, 1'h0, 1, 1, 0);
        init_ok.set_compare(UVM_CHECK);
        cfg_err  = uvm_reg_field::type_id::create("cfg_err");
        cfg_err.configure(this, 1, 1, "W1C", 1, 1'h0, 1, 1, 0);
        cfg_err.set_compare(UVM_CHECK);
        decerr   = uvm_reg_field::type_id::create("decerr");
        decerr.configure(this, 1, 2, "W1C", 1, 1'h0, 1, 1, 0);
        decerr.set_compare(UVM_CHECK);
        slverr   = uvm_reg_field::type_id::create("slverr");
        slverr.configure(this, 1, 3, "W1C", 1, 1'h0, 1, 1, 0);
        slverr.set_compare(UVM_CHECK);
        pwr_lost = uvm_reg_field::type_id::create("pwr_lost");
        pwr_lost.configure(this, 1, 4, "W1C", 1, 1'h0, 1, 1, 0);
        pwr_lost.set_compare(UVM_CHECK);
        id_mis   = uvm_reg_field::type_id::create("id_mis");
        id_mis.configure(this, 1, 5, "W1C", 1, 1'h0, 1, 1, 0);
        id_mis.set_compare(UVM_CHECK);
        lat_mis  = uvm_reg_field::type_id::create("lat_mis");
        lat_mis.configure(this, 1, 6, "W1C", 1, 1'h0, 1, 1, 0);
        lat_mis.set_compare(UVM_CHECK);
        cmd_done = uvm_reg_field::type_id::create("cmd_done");
        cmd_done.configure(this, 1, 7, "W1C", 1, 1'h0, 1, 1, 0);
        cmd_done.set_compare(UVM_CHECK);
        tmo      = uvm_reg_field::type_id::create("tmo");
        tmo.configure(this, 1, 8, "W1C", 1, 1'h0, 1, 1, 0);
        tmo.set_compare(UVM_CHECK);
        cap_ovr  = uvm_reg_field::type_id::create("cap_ovr");
        cap_ovr.configure(this, 1, 9, "W1C", 1, 1'h0, 1, 1, 0);
        cap_ovr.set_compare(UVM_CHECK);
        wr_lost  = uvm_reg_field::type_id::create("wr_lost");
        wr_lost.configure(this, 1, 10, "W1C", 1, 1'h0, 1, 1, 0);
        wr_lost.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_irq_en_reg extends uvm_reg;

    `uvm_object_utils(hr_irq_en_reg)

    rand uvm_reg_field init_ok;
    rand uvm_reg_field cfg_err;
    rand uvm_reg_field decerr;
    rand uvm_reg_field slverr;
    rand uvm_reg_field pwr_lost;
    rand uvm_reg_field id_mis;
    rand uvm_reg_field lat_mis;
    rand uvm_reg_field cmd_done;
    rand uvm_reg_field tmo;
    rand uvm_reg_field cap_ovr;
    rand uvm_reg_field wr_lost;

    function new(string name = "hr_irq_en_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        init_ok  = uvm_reg_field::type_id::create("init_ok");
        init_ok.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
        cfg_err  = uvm_reg_field::type_id::create("cfg_err");
        cfg_err.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        decerr   = uvm_reg_field::type_id::create("decerr");
        decerr.configure(this, 1, 2, "RW", 0, 1'h0, 1, 1, 0);
        slverr   = uvm_reg_field::type_id::create("slverr");
        slverr.configure(this, 1, 3, "RW", 0, 1'h0, 1, 1, 0);
        pwr_lost = uvm_reg_field::type_id::create("pwr_lost");
        pwr_lost.configure(this, 1, 4, "RW", 0, 1'h0, 1, 1, 0);
        id_mis   = uvm_reg_field::type_id::create("id_mis");
        id_mis.configure(this, 1, 5, "RW", 0, 1'h0, 1, 1, 0);
        lat_mis  = uvm_reg_field::type_id::create("lat_mis");
        lat_mis.configure(this, 1, 6, "RW", 0, 1'h0, 1, 1, 0);
        cmd_done = uvm_reg_field::type_id::create("cmd_done");
        cmd_done.configure(this, 1, 7, "RW", 0, 1'h0, 1, 1, 0);
        tmo      = uvm_reg_field::type_id::create("tmo");
        tmo.configure(this, 1, 8, "RW", 0, 1'h0, 1, 1, 0);
        cap_ovr  = uvm_reg_field::type_id::create("cap_ovr");
        cap_ovr.configure(this, 1, 9, "RW", 0, 1'h0, 1, 1, 0);
        wr_lost  = uvm_reg_field::type_id::create("wr_lost");
        wr_lost.configure(this, 1, 10, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class hr_irq_sts_reg extends uvm_reg;

    `uvm_object_utils(hr_irq_sts_reg)

    rand uvm_reg_field init_ok;
    rand uvm_reg_field cfg_err;
    rand uvm_reg_field decerr;
    rand uvm_reg_field slverr;
    rand uvm_reg_field pwr_lost;
    rand uvm_reg_field id_mis;
    rand uvm_reg_field lat_mis;
    rand uvm_reg_field cmd_done;
    rand uvm_reg_field tmo;
    rand uvm_reg_field cap_ovr;
    rand uvm_reg_field wr_lost;

    function new(string name = "hr_irq_sts_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        init_ok  = uvm_reg_field::type_id::create("init_ok");
        init_ok.configure(this, 1, 0, "RO", 1, 1'h0, 1, 0, 0);
        init_ok.set_compare(UVM_CHECK);
        cfg_err  = uvm_reg_field::type_id::create("cfg_err");
        cfg_err.configure(this, 1, 1, "RO", 1, 1'h0, 1, 0, 0);
        cfg_err.set_compare(UVM_CHECK);
        decerr   = uvm_reg_field::type_id::create("decerr");
        decerr.configure(this, 1, 2, "RO", 1, 1'h0, 1, 0, 0);
        decerr.set_compare(UVM_CHECK);
        slverr   = uvm_reg_field::type_id::create("slverr");
        slverr.configure(this, 1, 3, "RO", 1, 1'h0, 1, 0, 0);
        slverr.set_compare(UVM_CHECK);
        pwr_lost = uvm_reg_field::type_id::create("pwr_lost");
        pwr_lost.configure(this, 1, 4, "RO", 1, 1'h0, 1, 0, 0);
        pwr_lost.set_compare(UVM_CHECK);
        id_mis   = uvm_reg_field::type_id::create("id_mis");
        id_mis.configure(this, 1, 5, "RO", 1, 1'h0, 1, 0, 0);
        id_mis.set_compare(UVM_CHECK);
        lat_mis  = uvm_reg_field::type_id::create("lat_mis");
        lat_mis.configure(this, 1, 6, "RO", 1, 1'h0, 1, 0, 0);
        lat_mis.set_compare(UVM_CHECK);
        cmd_done = uvm_reg_field::type_id::create("cmd_done");
        cmd_done.configure(this, 1, 7, "RO", 1, 1'h0, 1, 0, 0);
        cmd_done.set_compare(UVM_CHECK);
        tmo      = uvm_reg_field::type_id::create("tmo");
        tmo.configure(this, 1, 8, "RO", 1, 1'h0, 1, 0, 0);
        tmo.set_compare(UVM_CHECK);
        cap_ovr  = uvm_reg_field::type_id::create("cap_ovr");
        cap_ovr.configure(this, 1, 9, "RO", 1, 1'h0, 1, 0, 0);
        cap_ovr.set_compare(UVM_CHECK);
        wr_lost  = uvm_reg_field::type_id::create("wr_lost");
        wr_lost.configure(this, 1, 10, "RO", 1, 1'h0, 1, 0, 0);
        wr_lost.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_irq_inj_reg extends uvm_reg;

    `uvm_object_utils(hr_irq_inj_reg)

    rand uvm_reg_field init_ok;
    rand uvm_reg_field cfg_err;
    rand uvm_reg_field decerr;
    rand uvm_reg_field slverr;
    rand uvm_reg_field pwr_lost;
    rand uvm_reg_field id_mis;
    rand uvm_reg_field lat_mis;
    rand uvm_reg_field cmd_done;
    rand uvm_reg_field tmo;
    rand uvm_reg_field cap_ovr;
    rand uvm_reg_field wr_lost;

    function new(string name = "hr_irq_inj_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        init_ok  = uvm_reg_field::type_id::create("init_ok");
        init_ok.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
        cfg_err  = uvm_reg_field::type_id::create("cfg_err");
        cfg_err.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        decerr   = uvm_reg_field::type_id::create("decerr");
        decerr.configure(this, 1, 2, "RW", 0, 1'h0, 1, 1, 0);
        slverr   = uvm_reg_field::type_id::create("slverr");
        slverr.configure(this, 1, 3, "RW", 0, 1'h0, 1, 1, 0);
        pwr_lost = uvm_reg_field::type_id::create("pwr_lost");
        pwr_lost.configure(this, 1, 4, "RW", 0, 1'h0, 1, 1, 0);
        id_mis   = uvm_reg_field::type_id::create("id_mis");
        id_mis.configure(this, 1, 5, "RW", 0, 1'h0, 1, 1, 0);
        lat_mis  = uvm_reg_field::type_id::create("lat_mis");
        lat_mis.configure(this, 1, 6, "RW", 0, 1'h0, 1, 1, 0);
        cmd_done = uvm_reg_field::type_id::create("cmd_done");
        cmd_done.configure(this, 1, 7, "RW", 0, 1'h0, 1, 1, 0);
        tmo      = uvm_reg_field::type_id::create("tmo");
        tmo.configure(this, 1, 8, "RW", 0, 1'h0, 1, 1, 0);
        cap_ovr  = uvm_reg_field::type_id::create("cap_ovr");
        cap_ovr.configure(this, 1, 9, "RW", 0, 1'h0, 1, 1, 0);
        wr_lost  = uvm_reg_field::type_id::create("wr_lost");
        wr_lost.configure(this, 1, 10, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class hr_err_cnt_reg extends uvm_reg;

    `uvm_object_utils(hr_err_cnt_reg)

    rand uvm_reg_field decerr_cnt;
    rand uvm_reg_field slverr_cnt;

    function new(string name = "hr_err_cnt_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        decerr_cnt = uvm_reg_field::type_id::create("decerr_cnt");
        decerr_cnt.configure(this, 16, 0, "RO", 1, 16'h0, 1, 0, 0);
        decerr_cnt.set_compare(UVM_CHECK);
        slverr_cnt = uvm_reg_field::type_id::create("slverr_cnt");
        slverr_cnt.configure(this, 16, 16, "RO", 1, 16'h0, 1, 0, 0);
        slverr_cnt.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_err_ra_reg extends uvm_reg;

    `uvm_object_utils(hr_err_ra_reg)

    rand uvm_reg_field addr;

    function new(string name = "hr_err_ra_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        addr = uvm_reg_field::type_id::create("addr");
        addr.configure(this, 32, 0, "RO", 1, 32'h0, 1, 0, 0);
        addr.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_err_ri_reg extends uvm_reg;

    `uvm_object_utils(hr_err_ri_reg)

    rand uvm_reg_field id;
    rand uvm_reg_field resp;
    rand uvm_reg_field valid;

    function new(string name = "hr_err_ri_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        id    = uvm_reg_field::type_id::create("id");
        id.configure(this, 4, 0, "RO", 1, 4'h0, 1, 0, 0);
        id.set_compare(UVM_CHECK);
        resp  = uvm_reg_field::type_id::create("resp");
        resp.configure(this, 2, 4, "RO", 1, 2'h0, 1, 0, 0);
        resp.set_compare(UVM_CHECK);
        valid = uvm_reg_field::type_id::create("valid");
        valid.configure(this, 1, 8, "RO", 1, 1'h0, 1, 0, 0);
        valid.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_err_wa_reg extends uvm_reg;

    `uvm_object_utils(hr_err_wa_reg)

    rand uvm_reg_field addr;

    function new(string name = "hr_err_wa_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        addr = uvm_reg_field::type_id::create("addr");
        addr.configure(this, 32, 0, "RO", 1, 32'h0, 1, 0, 0);
        addr.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_err_wi_reg extends uvm_reg;

    `uvm_object_utils(hr_err_wi_reg)

    rand uvm_reg_field id;
    rand uvm_reg_field resp;
    rand uvm_reg_field valid;

    function new(string name = "hr_err_wi_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        id    = uvm_reg_field::type_id::create("id");
        id.configure(this, 4, 0, "RO", 1, 4'h0, 1, 0, 0);
        id.set_compare(UVM_CHECK);
        resp  = uvm_reg_field::type_id::create("resp");
        resp.configure(this, 2, 4, "RO", 1, 2'h0, 1, 0, 0);
        resp.set_compare(UVM_CHECK);
        valid = uvm_reg_field::type_id::create("valid");
        valid.configure(this, 1, 8, "RO", 1, 1'h0, 1, 0, 0);
        valid.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_tmo_log_reg extends uvm_reg;

    `uvm_object_utils(hr_tmo_log_reg)

    rand uvm_reg_field valid;
    rand uvm_reg_field cs;
    rand uvm_reg_field wr;
    rand uvm_reg_field beats;
    rand uvm_reg_field cmd;
    rand uvm_reg_field wait_evt;

    function new(string name = "hr_tmo_log_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        valid    = uvm_reg_field::type_id::create("valid");
        valid.configure(this, 1, 0, "W1C", 1, 1'h0, 1, 1, 0);
        valid.set_compare(UVM_CHECK);
        cs       = uvm_reg_field::type_id::create("cs");
        cs.configure(this, 1, 1, "RO", 1, 1'h0, 1, 0, 0);
        cs.set_compare(UVM_CHECK);
        wr       = uvm_reg_field::type_id::create("wr");
        wr.configure(this, 1, 2, "RO", 1, 1'h0, 1, 0, 0);
        wr.set_compare(UVM_CHECK);
        beats    = uvm_reg_field::type_id::create("beats");
        beats.configure(this, 13, 3, "RO", 1, 13'h0, 1, 0, 0);
        beats.set_compare(UVM_CHECK);
        cmd      = uvm_reg_field::type_id::create("cmd");
        cmd.configure(this, 4, 16, "RO", 1, 4'h0, 1, 0, 0);
        cmd.set_compare(UVM_CHECK);
        wait_evt = uvm_reg_field::type_id::create("wait_evt");
        wait_evt.configure(this, 4, 20, "RO", 1, 4'h0, 1, 0, 0);
        wait_evt.set_compare(UVM_CHECK);
    endfunction

endclass

class hr_tmo_addr_reg extends uvm_reg;

    `uvm_object_utils(hr_tmo_addr_reg)

    rand uvm_reg_field addr;

    function new(string name = "hr_tmo_addr_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        addr = uvm_reg_field::type_id::create("addr");
        addr.configure(this, 32, 0, "RO", 1, 32'h0, 1, 0, 0);
        addr.set_compare(UVM_CHECK);
    endfunction

endclass

// Registers of one chip select

class hr_dev_cfg_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_cfg_reg)

    rand uvm_reg_field init_lat;
    rand uvm_reg_field fixed_lat;
    rand uvm_reg_field drive;
    rand uvm_reg_field hybrid;
    rand uvm_reg_field blen;
    rand uvm_reg_field pasr;

    function new(string name = "hr_dev_cfg_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        init_lat  = uvm_reg_field::type_id::create("init_lat");
        init_lat.configure(this, 5, 5, "RW", 0, 5'h7, 1, 1, 0);
        fixed_lat = uvm_reg_field::type_id::create("fixed_lat");
        fixed_lat.configure(this, 1, 10, "RW", 0, 1'h1, 1, 1, 0);
        drive     = uvm_reg_field::type_id::create("drive");
        drive.configure(this, 3, 11, "RW", 0, 3'h0, 1, 1, 0);
        hybrid    = uvm_reg_field::type_id::create("hybrid");
        hybrid.configure(this, 1, 14, "RW", 0, 1'h1, 1, 1, 0);
        blen      = uvm_reg_field::type_id::create("blen");
        blen.configure(this, 2, 15, "RW", 0, 2'h3, 1, 1, 0);
        pasr      = uvm_reg_field::type_id::create("pasr");
        pasr.configure(this, 3, 17, "RW", 0, 3'h0, 1, 1, 0);
    endfunction

endclass

class hr_dev_trst_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_trst_reg)

    rand uvm_reg_field t_rp;
    rand uvm_reg_field t_rh;

    function new(string name = "hr_dev_trst_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        t_rp = uvm_reg_field::type_id::create("t_rp");
        t_rp.configure(this, 16, 0, "RW", 0, 16'h50, 1, 1, 0);
        t_rh = uvm_reg_field::type_id::create("t_rh");
        t_rh.configure(this, 16, 16, "RW", 0, 16'h50, 1, 1, 0);
    endfunction

endclass

class hr_dev_trph_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_trph_reg)

    rand uvm_reg_field t_rph;

    function new(string name = "hr_dev_trph_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        t_rph = uvm_reg_field::type_id::create("t_rph");
        t_rph.configure(this, 16, 0, "RW", 0, 16'hA0, 1, 1, 0);
    endfunction

endclass

class hr_dev_tvcs_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_tvcs_reg)

    rand uvm_reg_field t_vcs;

    function new(string name = "hr_dev_tvcs_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        t_vcs = uvm_reg_field::type_id::create("t_vcs");
        t_vcs.configure(this, 16, 0, "RW", 0, 16'h9C40, 1, 1, 0);
    endfunction

endclass

class hr_dev_tmin_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_tmin_reg)

    rand uvm_reg_field t_cshi;
    rand uvm_reg_field t_rwr;
    rand uvm_reg_field t_css;

    function new(string name = "hr_dev_tmin_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        t_cshi = uvm_reg_field::type_id::create("t_cshi");
        t_cshi.configure(this, 8, 0, "RW", 0, 8'h2, 1, 1, 0);
        t_rwr  = uvm_reg_field::type_id::create("t_rwr");
        t_rwr.configure(this, 8, 8, "RW", 0, 8'h7, 1, 1, 0);
        t_css  = uvm_reg_field::type_id::create("t_css");
        t_css.configure(this, 8, 16, "RW", 0, 8'h1, 1, 1, 0);
    endfunction

endclass

class hr_dev_tcsm_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_tcsm_reg)

    rand uvm_reg_field t_csm;

    function new(string name = "hr_dev_tcsm_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        t_csm = uvm_reg_field::type_id::create("t_csm");
        t_csm.configure(this, 16, 0, "RW", 0, 16'hA0, 1, 1, 0);
    endfunction

endclass

class hr_dev_rcap_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_rcap_reg)

    rand uvm_reg_field tap;

    function new(string name = "hr_dev_rcap_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        tap = uvm_reg_field::type_id::create("tap");
        tap.configure(this, 8, 0, "RW", 0, 8'h0, 1, 1, 0);
    endfunction

endclass

class hr_dev_id_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_id_reg)

    rand uvm_reg_field id0_exp;
    rand uvm_reg_field id_chk_en;

    function new(string name = "hr_dev_id_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        id0_exp   = uvm_reg_field::type_id::create("id0_exp");
        id0_exp.configure(this, 16, 0, "RW", 0, 16'h0, 1, 1, 0);
        id_chk_en = uvm_reg_field::type_id::create("id_chk_en");
        id_chk_en.configure(this, 1, 16, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class hr_dev_tmo_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_tmo_reg)

    rand uvm_reg_field t_tmo;

    function new(string name = "hr_dev_tmo_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        t_tmo = uvm_reg_field::type_id::create("t_tmo");
        t_tmo.configure(this, 16, 0, "RW", 0, 16'h200, 1, 1, 0);
    endfunction

endclass

class hr_dev_idr_reg extends uvm_reg;

    `uvm_object_utils(hr_dev_idr_reg)

    rand uvm_reg_field id0_act;

    function new(string name = "hr_dev_idr_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        id0_act = uvm_reg_field::type_id::create("id0_act");
        id0_act.configure(this, 16, 0, "RO", 1, 16'h0, 1, 0, 0);
        id0_act.set_compare(UVM_CHECK);
    endfunction

endclass
