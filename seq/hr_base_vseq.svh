// Tasks that do what the software driver of the controller would do, and AXI helpers.
class hr_base_vseq extends uvm_sequence #(uvm_sequence_item);

    `uvm_object_utils(hr_base_vseq)
    `uvm_declare_p_sequencer(hr_vsequencer)

    localparam int INIT_OK = 0, CFG_ERR = 1, DECERR = 2, SLVERR = 3, PWR_LOST = 4, ID_MIS = 5,
                   LAT_MIS = 6, CMD_DONE = 7, TMO = 8, CAP_OVR = 9, WR_LOST = 10;

    hr_reg_block regs;
    hr_env_cfg   cfg;
    hr_setup     setup;

    function new(string name = "hr_base_vseq");
        super.new(name);
    endfunction

    virtual task pre_start();
        regs = p_sequencer.regs;
        cfg  = p_sequencer.cfg;
        setup = hr_setup::type_id::create("setup");
        setup.set_fast();
    endtask

    // ------------------------------------------------------------------ resets

    task reset_all();
        p_sequencer.ctrl.pwr_good   = 1'b1;
        p_sequencer.ctrl.rst_n_core = 1'b0;
        p_sequencer.ctrl.rst_n_apb  = 1'b0;
        regs.reset();
        #60ns;
        p_sequencer.ctrl.rst_n_core = 1'b1;
        p_sequencer.ctrl.rst_n_apb  = 1'b1;
        #60ns;
    endtask

    // --------------------------------------------------------------- registers

    task write_reg(uvm_reg r, bit [31:0] value);
        uvm_status_e status;
        r.write(status, value, .parent(this));
        if (status != UVM_IS_OK)
            `uvm_error("VSEQ", {"write failed: ", r.get_full_name()})
    endtask

    task read_reg(uvm_reg r, output bit [31:0] value);
        uvm_status_e   status;
        uvm_reg_data_t data;
        r.read(status, data, .parent(this));
        value = data[31:0];
        if (status != UVM_IS_OK)
            `uvm_error("VSEQ", {"read failed: ", r.get_full_name()})
    endtask

    task expect_reg(uvm_reg r, bit [31:0] expected, bit [31:0] mask = '1, string what = "");
        bit [31:0] value;
        read_reg(r, value);
        if ((value & mask) !== (expected & mask))
            `uvm_error("VSEQ", $sformatf("%s %s = %08h, expected %08h, mask %08h", what, r.get_name(),
                                         value, expected, mask))
    endtask

    task bus_access(bit write, bit [15:0] addr, inout bit [31:0] data, output bit slverr, input bit [3:0] strb = 4'hF);
        apb_access_seq s = apb_access_seq::type_id::create("s");
        s.addr  = addr;
        s.write = write;
        s.data  = data;
        s.strb  = strb;
        s.start(p_sequencer.apb_sqr);
        data   = s.data;
        slverr = s.slverr;
    endtask

    // Reads and clears the raw events, and compares them
    task expect_events(bit [10:0] expected, string what, bit [10:0] mask = '1);
        bit [31:0] raw;
        read_reg(regs.irq_raw, raw);
        if ((raw[10:0] & mask) !== (expected & mask))
            `uvm_error("VSEQ", $sformatf("%s: events %03h, expected %03h", what, raw[10:0], expected))
        write_reg(regs.irq_raw, raw);
    endtask

    // --------------------------------------------------------------- start, stop

    function bit [31:0] ctrl_value(bit en);
        return {25'd0, 1'b0, setup.tmo_act, setup.merge_en, setup.arb_mode, setup.wr_posted, en};
    endfunction

    task program_setup();
        write_reg(regs.clk, {22'd0, setup.ck_phase, setup.ck_diff, setup.ck_div});
        for (int i = 0; i < cfg.num_cs; i++) begin
            write_reg(regs.dev[i].cfg, {12'd0, setup.pasr[i], setup.blen[i], setup.hybrid[i], setup.drive[i],
                                        setup.fixed_lat[i], setup.init_lat[i], 5'd0});
            write_reg(regs.dev[i].trst, {setup.t_rh[i], setup.t_rp[i]});
            write_reg(regs.dev[i].trph, setup.t_rph[i]);
            write_reg(regs.dev[i].tvcs, setup.t_vcs[i]);
            write_reg(regs.dev[i].tmin, {8'd0, setup.t_css[i], setup.t_rwr[i], setup.t_cshi[i]});
            write_reg(regs.dev[i].tcsm, setup.t_csm[i]);
            write_reg(regs.dev[i].rcap, setup.tap[i]);
            write_reg(regs.dev[i].tmo, setup.t_tmo[i]);
        end
        // The board delays CK when the controller does not centre it
        p_sequencer.hb.ck_delay_ns = setup.ck_phase ? setup.ck_div * 2.5 / 4.0 : 0.0;
    endtask

    task enable();
        write_reg(regs.ctrl, ctrl_value(1'b1));
    endtask

    task wait_ready();
        bit [31:0] v;
        int        n = 0;
        do begin
            read_reg(regs.sts, v);
            if (++n > 20000)
                `uvm_fatal("VSEQ", $sformatf("the start-up does not end, hr_sts=%08h", v))
        end while (!v[1]);
    endtask

    task start_up();
        program_setup();
        enable();
        wait_ready();
    endtask

    // Finishes accepted work. The content of the devices is lost.
    task stop();
        int n = 0;
        write_reg(regs.ctrl, ctrl_value(1'b0));
        while (p_sequencer.hb.rst_n !== 1'b0) begin
            #10ns;
            if (++n > 100_000)
                `uvm_fatal("VSEQ", "the controller does not stop")
        end
    endtask

    task restart();
        if (regs.ctrl.en.get_mirrored_value())
            stop();
        start_up();
    endtask

    // --------------------------------------------------------------------- AXI

    function axi_item new_item(string name = "item");
        new_item = axi_item::type_id::create(name);
        new_item.bus_bytes = cfg.axi_bytes;
    endfunction

    function axi_item make_item(bit write, bit [31:0] addr, int len = 0, int size = -1,
                                axi_burst_e burst = AXI_INCR, axi_strb_e strb = STRB_FULL, int id = 0);
        make_item          = new_item();
        make_item.write    = write;
        make_item.addr     = addr;
        make_item.len      = len;
        make_item.size     = (size < 0) ? $clog2(cfg.axi_bytes) : size;
        make_item.burst    = burst;
        make_item.strb_mode = strb;
        make_item.id       = id;
        make_item.fill();
    endfunction

    // Queues the item and returns
    task send(axi_item item);
        axi_send_seq s = axi_send_seq::type_id::create("s");
        s.item = item;
        s.start(p_sequencer.axi_sqr);
    endtask

    task run_item(axi_item item);
        send(item);
        wait_item(item);
    endtask

    task wait_item(axi_item item);
        fork
            begin
                fork
                    wait (item.finished);
                    begin
                        #500us;
                        `uvm_fatal("VSEQ", {"no response: ", item.convert2string()})
                    end
                join_any
                disable fork;
            end
        join
    endtask

    // All requests are answered and the controller reports that it is idle
    task wait_idle();
        int n = 0;
        while (!(p_sequencer.axi_drv.idle() && p_sequencer.scoreboard.idle() && p_sequencer.ctrl.idle === 1'b1)) begin
            #10ns;
            if (++n > 100_000)
                `uvm_fatal("VSEQ", "the controller does not become idle")
        end
    endtask

    task write_read(bit [31:0] addr, int len, int size, axi_burst_e burst, axi_strb_e strb = STRB_FULL);
        send(make_item(1, addr, len, size, burst, strb, $urandom_range(3)));
        send(make_item(0, addr, len, size, burst, strb, $urandom_range(3)));
    endtask

    function void expect_resp(axi_item item, axi_resp_e expected);
        if (item.worst_resp() != expected)
            `uvm_error("VSEQ", $sformatf("%s got %s, expected %s", item.convert2string(),
                                         item.worst_resp().name(), expected.name()))
    endfunction

    // Random traffic around the interesting addresses
    task random_traffic(int items, int error_percent = 5);
        axi_item   item;
        bit [31:0] base;
        repeat (items) begin
            item = new_item();
            case ($urandom_range(7))
                0:       base = 32'h0000_0000;
                1:       base = 32'h0000_0380;                        // end of a page
                2:       base = cfg.mem_bytes - 32'h100;              // end of the first device
                3:       base = (cfg.num_cs - 1) * cfg.mem_bytes;     // start of the last device
                4:       base = cfg.aperture() - 32'h100;
                5:       base = {$urandom_range(32'h1FF), 16'h0000};
                default: base = 32'h0000_1000;                        // busy place, for hazards
            endcase
            if ($urandom_range(99) < error_percent) begin
                item.c_burst.constraint_mode(0);
                if ($urandom_range(1))
                    base = cfg.aperture() + $urandom_range(3) * 32'h1000_0000;
                if (!item.randomize() with { addr inside {[base : base + 32'hFF]}; burst != 2'b11; id < 4;
                                             $countones(len) < 5; len < 16; })
                    `uvm_error("VSEQ", "randomize failed")
            end else if (!item.randomize() with { addr inside {[base : base + 32'hFF]}; id < 4; })
                `uvm_error("VSEQ", "randomize failed")
            send(item);
        end
    endtask

    function void random_setup();
        if (!setup.randomize())
            `uvm_error("VSEQ", "randomize failed")
        foreach (p_sequencer.dev_cfg[i]) begin
            if (!p_sequencer.dev_cfg[i].randomize())
                `uvm_error("VSEQ", "randomize failed")
            p_sequencer.dev_cfg[i].refresh_percent = $urandom_range(100);
        end
    endfunction

endclass
