// Start-up: reset values, random timing, illegal fields, device ID, disable and restart
class hr_init_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_init_vseq)

    function new(string name = "hr_init_vseq");
        super.new(name);
    endfunction

    virtual task body();
        // Only the enable bit, all other registers with their reset values
        reset_all();
        write_reg(regs.ctrl, 32'h11);
        wait_ready();
        expect_events(1 << INIT_OK, "start with reset values");
        run_item(make_item(1, 32'h40, 7));
        run_item(make_item(0, 32'h40, 7));
        setup.merge_en = 1;
        stop();

        device_id();
        illegal_fields();
        stop_in_start_up();
        repeat (6) begin
            random_setup();
            start_up();
            expect_events(1 << INIT_OK, "random start");
            expect_reg(regs.sts, 32'h0000_006E, 32'h0000_7FFF, "ready");
            write_read($urandom_range(32'hFFF) & ~32'h3F, 15, 2, AXI_INCR);
            wait_idle();
            stop();
            expect_reg(regs.sts, 32'h0000_0028, 32'h0000_7FFF, "stopped");
        end
    endtask

    task device_id();
        setup.set_fast();
        for (int i = 0; i < 3; i++) begin
            bit wrong = (i == 1);
            bit check = (i != 2);
            for (int cs = 0; cs < cfg.num_cs; cs++)
                write_reg(regs.dev[cs].id_chk, {15'd0, check,
                          16'(p_sequencer.dev_cfg[cs].id0 ^ ((wrong || !check) ? 16'h0100 : 16'h0000))});
            start_up();
            expect_events((1 << INIT_OK) | (wrong << ID_MIS), "device ID");
            for (int cs = 0; cs < cfg.num_cs; cs++)
                expect_reg(regs.dev[cs].idr, p_sequencer.dev_cfg[cs].id0);
            run_item(make_item(0, 32'h100, 3));
            stop();
        end
    endtask

    task illegal_fields();
        int        last = cfg.num_cs - 1;
        bit [31:0] good;
        setup.set_fast();
        program_setup();
        try_field(regs.clk, 32'h0, 0);
        try_field(regs.clk, 32'h1, 0);
        try_field(regs.clk, 32'h3, 0);
        try_field(regs.clk, 32'hFF, 0);
        try_field(regs.clk, 32'hFE, 1);
        for (int lat = 0; lat < 12; lat++) begin
            good = regs.dev[last].cfg.get_mirrored_value();
            try_field(regs.dev[last].cfg, (good & ~32'h3E0) | (lat << 5), lat inside {[3:8]});
        end
        try_field(regs.dev[last].trst, 32'h000A_0000, 0);
        try_field(regs.dev[last].trst, 32'h0000_000A, 0);
        try_field(regs.dev[last].trph, 0, 0);
        try_field(regs.dev[last].tvcs, 0, 0);
        try_field(regs.dev[last].tmin, 32'h0001_0700, 0);
        try_field(regs.dev[last].tcsm, setup.min_csm(last) - 1, 0);
        try_field(regs.dev[last].tcsm, setup.min_csm(last), 1);
        try_field(regs.dev[last].tcsm, 800, 1);
        try_field(regs.dev[last].tcsm, 801, 0);
        try_field(regs.dev[last].tmo, 0, 1);
        try_field(regs.dev[last].tmo, 1, 0);
        try_field(regs.dev[last].tmo, 15, 0);
        try_field(regs.dev[last].tmo, 16, 1);
        if (cfg.num_cs == 1)
            try_field(regs.dev[1].tvcs, 0, 1);      // no effect without a second device
    endtask

    // Checks cfg_valid and, for an illegal value, that the controller refuses to start
    task try_field(uvm_reg r, bit [31:0] value, bit legal);
        bit [31:0] good = r.get_mirrored_value();
        string     what = $sformatf("%s = %08h", r.get_name(), value);
        write_reg(r, value);
        #50ns;
        expect_reg(regs.sts, legal << 3, 32'h8, what);
        if (!legal) begin
            enable();
            #200ns;
            expect_events(1 << CFG_ERR, what);
            write_reg(r, good);                      // not enough to start
            #500ns;
            expect_reg(regs.sts, 32'h28, 32'h7FFF, {what, " corrected"});
            write_reg(regs.ctrl, ctrl_value(0));
            if ($urandom_range(3) == 0) begin
                enable();
                wait_ready();
                expect_events(1 << INIT_OK, {what, " corrected and enabled"});
                stop();
            end
        end else
            write_reg(r, good);
    endtask

    // Clears the enable at different points of the start-up
    task stop_in_start_up();
        setup.set_fast();
        program_setup();
        for (int i = 0; i < 12; i++) begin
            enable();
            #(i * 60ns);
            stop();
            expect_reg(regs.sts, 32'h28, 32'h7FFB, "stopped in the start-up");
        end
        write_reg(regs.irq_raw, '1);
        enable();
        wait_ready();
        // Disable and enable again at once: the controller stops and starts again
        send(make_item(1, 32'h200, 31));
        #50ns;
        write_reg(regs.ctrl, ctrl_value(0));
        enable();
        @(negedge p_sequencer.hb.rst_n);
        wait_ready();
        wait_idle();
        stop();
        write_reg(regs.irq_raw, '1);
    endtask

endclass
