// A device that stops answering, and extra strobe edges
class hr_timeout_vseq extends hr_cmd_vseq;

    `uvm_object_utils(hr_timeout_vseq)

    function new(string name = "hr_timeout_vseq");
        super.new(name);
    endfunction

    virtual task body();
        reset_all();
        p_sequencer.axi.set_fast();
        for (int action = 0; action < 2; action++) begin
            for (int cs = 0; cs < cfg.num_cs; cs++) begin
                memory_read(action, cs, DEV_MUTE, 0);
                memory_read(action, cs, DEV_STOP, 5);
            end
            register_read(action);
            during_start_up(action);
        end
        first_log_stays();
        posted_write_lost();
        extra_strobes();
        no_limit();
    endtask

    task begin_fault(int cs, device_fault_e fault, int after, int count = 1, bit in_registers = 0);
        p_sequencer.dev_cfg[cs].fault       = fault;
        p_sequencer.dev_cfg[cs].fault_after = after;
        p_sequencer.dev_cfg[cs].fault_reg   = in_registers;
        p_sequencer.dev_cfg[cs].fault_count = count;
        p_sequencer.scoreboard.allow_slverr = 1'b1;
    endtask

    task prepare(bit action);
        setup.set_fast();
        setup.tmo_act = action;
        foreach (setup.t_tmo[i])
            setup.t_tmo[i] = 16 + $urandom_range(60);
        restart();
        write_reg(regs.irq_raw, '1);
        write_reg(regs.tmo_log, 1);
    endtask

    task resume();
        write_reg(regs.ctrl, ctrl_value(1) | 32'h40);
        wait_ready();
        expect_reg(regs.sts, 0, 32'h4000, "after resume");
        expect_reg(regs.ctrl, ctrl_value(1), '1, "after resume");
    endtask

    task check_log(bit cs, bit [31:0] addr, int units);
        bit [31:0] log = {16'd0, 13'(units * cfg.dq_w / 8), 1'b0, cs, 1'b1};
        expect_reg(regs.tmo_log, log, 32'h0000_FFFF, "timeout log");
        expect_reg(regs.tmo_addr, addr, '1, "timeout log");
    endtask

    task memory_read(bit action, bit cs, device_fault_e fault, int after);
        bit [31:0] base = cs * cfg.mem_bytes + 32'h700;
        axi_item   bad, late;
        prepare(action);
        bad = make_item(0, base, 32 / cfg.axi_bytes - 1);
        begin_fault(cs, fault, after);
        send(bad);
        send(make_item(1, base + 32'h80, 32 / cfg.axi_bytes - 1));
        send(make_item(0, base + 32'h40, 3));
        wait_item(bad);
        expect_resp(bad, RESP_SLVERR);
        foreach (bad.resp[i])
            if (i >= (after * cfg.unit_bytes() + cfg.axi_bytes - 1) / cfg.axi_bytes && bad.resp[i] != RESP_SLVERR)
                `uvm_error("VSEQ", "beat without data and without an error")
            else if (i < after * cfg.unit_bytes() / cfg.axi_bytes && bad.resp[i] != RESP_OKAY)
                `uvm_error("VSEQ", "error on a beat that was received")
        if (fault == DEV_MUTE)
            check_limit(cs, bad);
        p_sequencer.coverage.cg_timeout.sample(action, 0, 1);
        if (action) begin
            @(negedge p_sequencer.hb.rst_n or posedge p_sequencer.hb.rst_n);
            wait_ready();
            expect_events((1 << TMO) | (1 << INIT_OK), "timeout with restart");
        end else begin
            #1us;
            expect_events(1 << TMO, "timeout with hold");
            expect_reg(regs.sts, 32'h4002, 32'h4002, "hold");
            if (p_sequencer.scoreboard.open_reads() + p_sequencer.scoreboard.open_writes() != 0)
                `uvm_error("VSEQ", "accepted requests are not finished in the hold state")
            // New requests wait, device commands work
            late = make_item(0, base + 32'hC0, 3);
            send(late);
            check_read(cs, ADDR_ID0, p_sequencer.dev_cfg[cs].id0);
            if (late.finished)
                `uvm_error("VSEQ", "request accepted in the hold state")
            resume();
            write_reg(regs.irq_raw, '1);
        end
        check_log(cs, base, after);
        write_reg(regs.tmo_log, 1);
        expect_reg(regs.tmo_log, 0, 32'h1, "cleared log");
        wait_idle();
        p_sequencer.scoreboard.resync();
        write_read(base, 15, 2, AXI_INCR);
        wait_idle();
    endtask

    // The clocks between the first expected word and the end of the request
    function void check_limit(bit cs, axi_item item);
        hyperbus_txn t     = p_sequencer.log[$];
        int          limit = setup.t_tmo[cs];
        int          waited = (item.end_time - t.start_time) / (setup.ck_div * cfg.core_period)
                              - setup.t_css[cs] - 3 - t.latency;
        `uvm_info("VSEQ", $sformatf("timeout after %0d clocks, t_tmo = %0d", waited, limit), UVM_LOW)
        if (waited < limit || waited > limit + 8)
            `uvm_error("VSEQ", $sformatf("timeout after %0d clocks, t_tmo = %0d", waited, limit))
    endfunction

    task register_read(bit action);
        bit [31:0] v;
        prepare(action);
        begin_fault(0, DEV_MUTE, 0, 1, 1);
        write_reg(regs.cmd_addr, ADDR_ID1);
        write_reg(regs.cmd, 32'h1);
        do read_reg(regs.cmd_rdata, v); while (v[17:16] == 0);
        if (v[17:16] != 2'b10)
            `uvm_error("VSEQ", "command without data and without err")
        write_reg(regs.cmd_rdata, 32'h0003_0000);
        p_sequencer.coverage.cg_timeout.sample(action, 1, 1);
        if (action)
            wait_ready();
        else
            resume();
        expect_events((1 << TMO) | (action << INIT_OK), "timeout of a command");
        p_sequencer.scoreboard.resync();
        check_read(0, ADDR_ID1, p_sequencer.dev_cfg[0].id1);
    endtask

    // With restart the first timeout is repaired without software, the second one is not
    task during_start_up(bit action);
        bit [31:0] v;
        int        n = 0;
        setup.set_fast();
        setup.tmo_act = action;
        if (regs.ctrl.en.get_mirrored_value())
            stop();
        write_reg(regs.irq_raw, '1);
        program_setup();
        begin_fault(0, DEV_MUTE, 0, 1 + action, 1);
        enable();
        do begin
            read_reg(regs.sts, v);
            if (++n > 2000)
                `uvm_fatal("VSEQ", "no hold state after a failed start-up")
        end while (!v[14]);
        if (v[1])
            `uvm_error("VSEQ", "init_done after a failed start-up")
        if (p_sequencer.dev_cfg[0].fault_count != 0)
            `uvm_error("VSEQ", "hold state too early")
        p_sequencer.coverage.cg_timeout.sample(action, 1, 0);
        expect_events(1 << TMO, "timeout of the start-up");
        resume();
        expect_events(1 << INIT_OK, "start after resume");
        if (action) begin
            stop();
            begin_fault(0, DEV_MUTE, 0, 1, 1);
            enable();
            wait_ready();
            expect_events((1 << TMO) | (1 << INIT_OK), "repaired start-up");
        end
        p_sequencer.scoreboard.resync();
        write_read(32'h800, 7, 2, AXI_INCR);
        wait_idle();
    endtask

    task first_log_stays();
        prepare(0);
        for (int i = 0; i < 2; i++) begin
            begin_fault(0, DEV_MUTE, 0);
            run_item(make_item(0, 32'h1100 + 32'h100 * i, 0));
            resume();
            check_log(0, 32'h1100, 0);
        end
        wait_idle();
        p_sequencer.scoreboard.resync();
        write_reg(regs.tmo_log, 1);
        write_reg(regs.irq_raw, '1);
    endtask

    task posted_write_lost();
        setup.wr_posted = 1;
        setup.arb_mode  = 1;
        restart();
        write_reg(regs.irq_raw, '1);
        begin_fault(0, DEV_MUTE, 0);
        send(make_item(0, 32'h1200, 31));
        #20ns;
        send(make_item(1, 32'h1300, 7));
        wait (p_sequencer.axi_drv.idle());
        #200ns;
        expect_events((1 << TMO) | (1 << WR_LOST), "lost posted write");
        resume();
        wait_idle();
        p_sequencer.scoreboard.resync();
        write_read(32'h1300, 7, 2, AXI_INCR);
        wait_idle();
        setup.set_fast();
    endtask

    task extra_strobes();
        restart();
        write_reg(regs.irq_raw, '1);
        begin_fault(0, DEV_EXTRA, 6);
        p_sequencer.scoreboard.ignore_read_data = 1;
        run_item(make_item(0, 32'h1400, 15));
        wait_idle();
        expect_events(1 << CAP_OVR, "extra strobes", 1 << CAP_OVR);
        p_sequencer.scoreboard.resync();
        repeat (3)
            write_read(32'h1400, 15, 2, AXI_INCR);
        wait_idle();
        write_reg(regs.irq_raw, '1);
    endtask

    // t_tmo = 0: the controller waits until it is reset
    task no_limit();
        axi_item item = make_item(0, 32'h1500, 3);
        foreach (setup.t_tmo[i])
            setup.t_tmo[i] = 0;
        restart();
        write_reg(regs.irq_raw, '1);
        begin_fault(0, DEV_MUTE, 0);
        send(item);
        #10us;
        expect_events(0, "no time limit");
        if (item.finished)
            `uvm_error("VSEQ", "response without data")
        reset_all();
        p_sequencer.scoreboard.allow_slverr = 0;
        setup.set_fast();
    endtask

endclass
