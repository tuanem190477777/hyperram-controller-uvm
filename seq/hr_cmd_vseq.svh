// Device registers through the command port
class hr_cmd_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_cmd_vseq)

    function new(string name = "hr_cmd_vseq");
        super.new(name);
    endfunction

    virtual task body();
        bit [15:0] value, data;
        bit [31:0] addr;
        bit        err;
        int        rejected = 0;

        reset_all();
        p_sequencer.axi.set_fast();
        program_setup();

        // Not possible before the start-up
        command(0, 0, ADDR_ID0, 0, value, err);
        if (!err)
            `uvm_error("VSEQ", "command accepted before the start-up")
        expect_events(0, "refused command");

        start_up();
        expect_events(1 << INIT_OK, "start");
        for (int cs = 0; cs < cfg.num_cs; cs++) begin
            check_read(cs, ADDR_ID0, p_sequencer.dev_cfg[cs].id0);
            check_read(cs, ADDR_ID1, p_sequencer.dev_cfg[cs].id1);
            check_read(cs, ADDR_CR0, p_sequencer.device[cs].cr0);
            check_read(cs, ADDR_CR1, p_sequencer.device[cs].cr1);

            // During traffic
            repeat (8) begin
                addr = $urandom() | 32'h1000;
                data = $urandom();
                fork
                    random_traffic(4);
                    begin
                        command(1, cs, addr, data, value, err);
                        check_read(cs, addr, data);
                    end
                join
            end
            wait_idle();
            write_reg(regs.irq_raw, '1);

            // Another latency in CR0 is reported. The original value is written back at once.
            value = p_sequencer.device[cs].cr0;
            change_cr0(cs, value ^ 16'h0010, 1);
            change_cr0(cs, value, 0);
            change_cr0(cs, value ^ 16'h7000, 0);       // only the drive strength
            change_cr0(cs, value, 0);
        end

        // Cleared enable while the command still waits for a long access
        setup.ck_div = 16;
        for (int i = 0; i < 6; i++) begin
            restart();
            send(make_item(0, 32'h1000, 255));
            #(i * 300ns);
            write_reg(regs.cmd_addr, ADDR_ID0);
            write_reg(regs.cmd, 32'h1);
            write_reg(regs.ctrl, ctrl_value(0));
            finish_command(value, err);
            rejected += err;
            wait (p_sequencer.hb.rst_n === 1'b0);
            if (!p_sequencer.axi_drv.idle())
                wait_ready_then_idle();
        end
        if (rejected == 0)
            `uvm_error("VSEQ", "a waiting command was never refused")
        if (regs.ctrl.en.get_mirrored_value())
            stop();
        setup.set_fast();
        write_reg(regs.irq_raw, '1);
    endtask

    task wait_ready_then_idle();
        enable();
        wait_ready();
        wait_idle();
    endtask

    task command(bit write, bit cs, bit [31:0] addr, bit [15:0] data, output bit [15:0] value, output bit err);
        write_reg(regs.cmd_addr, addr);
        write_reg(regs.cmd_wdata, data);
        write_reg(regs.cmd, {29'd0, cs, write, 1'b1});
        finish_command(value, err);
    endtask

    task finish_command(output bit [15:0] value, output bit err);
        bit [31:0] v;
        int        n = 0;
        do begin
            read_reg(regs.cmd_rdata, v);
            if (++n > 2000)
                `uvm_fatal("VSEQ", "the device command does not end")
        end while (v[17:16] == 0);
        if (v[17:16] == 2'b11)
            `uvm_error("VSEQ", "command with done and err")
        value = v[15:0];
        err   = v[17];
        write_reg(regs.cmd_rdata, 32'h0003_0000);
        expect_reg(regs.cmd_rdata, 0, 32'h0003_0000, "cleared");
        expect_reg(regs.cmd, 0, 32'h1, "after the command");
    endtask

    task check_read(bit cs, bit [31:0] addr, bit [15:0] expected);
        bit [15:0] value;
        bit        err;
        command(0, cs, addr, 0, value, err);
        if (err || value !== expected)
            `uvm_error("VSEQ", $sformatf("device %0d register %08h = %04h, expected %04h, err=%0b", cs, addr, value, expected, err))
    endtask

    task change_cr0(bit cs, bit [15:0] data, bit mismatch);
        bit [15:0] value;
        bit        err;
        command(1, cs, ADDR_CR0, data, value, err);
        if (err || p_sequencer.device[cs].cr0 !== data)
            `uvm_error("VSEQ", "CR0 was not written")
        expect_events((1 << CMD_DONE) | (mismatch << LAT_MIS), "write of CR0");
    endtask

endclass
