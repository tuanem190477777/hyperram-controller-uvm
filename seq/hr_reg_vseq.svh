// Reset values, bit bash, interrupt registers and refused APB accesses
class hr_reg_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_reg_vseq)

    function new(string name = "hr_reg_vseq");
        super.new(name);
    endfunction

    virtual task body();
        uvm_reg_hw_reset_seq reset_seq = uvm_reg_hw_reset_seq::type_id::create("reset_seq");
        uvm_reg_bit_bash_seq bash_seq  = uvm_reg_bit_bash_seq::type_id::create("bash_seq");

        reset_all();
        reset_seq.model = regs;
        reset_seq.start(null);

        // These start something or depend on other registers. They are checked below.
        no_bit_bash(regs.ctrl);
        no_bit_bash(regs.sts);
        no_bit_bash(regs.cmd);
        no_bit_bash(regs.irq_inj);
        bash_seq.model = regs;
        bash_seq.start(null);
        reset_all();

        for (int i = 0; i < 32; i++) begin
            write_reg(regs.ctrl, i << 1);
            expect_reg(regs.ctrl, i << 1);
        end
        for (int i = 0; i < 4; i++) begin
            write_reg(regs.cmd, i << 1);
            expect_reg(regs.cmd, i << 1);
        end
        // Read-only
        write_reg(regs.sts, '1);
        expect_reg(regs.sts, 32'h28);
        write_reg(regs.irq_sts, '1);
        expect_reg(regs.irq_sts, 0);
        interrupts();
        refused();
    endtask

    function void no_bit_bash(uvm_reg r);
        uvm_resource_db #(bit)::set({"REG::", r.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1, null);
    endfunction

    task expect_irq(bit expected, int number);
        #20ns;
        if (p_sequencer.ctrl.irq !== expected)
            `uvm_error("VSEQ", $sformatf("event %0d: interrupt is %b, expected %b", number, p_sequencer.ctrl.irq, expected))
    endtask

    task interrupts();
        write_reg(regs.irq_inj, 0);
        write_reg(regs.irq_raw, '1);
        for (int i = 0; i <= 10; i++) begin
            write_reg(regs.irq_en, 0);
            write_reg(regs.irq_inj, 1 << i);
            expect_reg(regs.irq_inj, 1 << i);
            expect_reg(regs.irq_raw, 1 << i);
            expect_reg(regs.irq_sts, 0);
            expect_irq(0, i);
            write_reg(regs.irq_en, ~(1 << i));       // all others
            expect_irq(0, i);
            write_reg(regs.irq_en, 1 << i);
            expect_reg(regs.irq_sts, 1 << i);
            expect_irq(1, i);
            expect_reg(regs.irq_raw, 1 << i);
            write_reg(regs.irq_raw, ~(1 << i));      // must not clear it
            expect_reg(regs.irq_raw, 1 << i);
            write_reg(regs.irq_raw, 1 << i);
            expect_reg(regs.irq_raw, 0);             // the injection bit is still 1
            expect_irq(0, i);
            write_reg(regs.irq_inj, 0);
            expect_reg(regs.irq_raw, 0);
        end
        write_reg(regs.irq_en, 0);
    endtask

    task refuse(bit write, bit [15:0] addr, bit [3:0] strb = 4'hF);
        bit [31:0] data = 32'hFFFF_FFFF;
        bit        slverr;
        bus_access(write, addr, data, slverr, strb);
        if (!slverr)
            `uvm_error("VSEQ", $sformatf("%s of %04h was not refused", write ? "write" : "read", addr))
    endtask

    task refused();
        bit [15:0] hole[$] = '{16'h0050, 16'h0054, 16'h00FC, 16'h0128, 16'h01FC, 16'h0228, 16'h0300, 16'h1000, 16'hFFFC};
        foreach (hole[i]) begin
            refuse(0, hole[i]);
            refuse(1, hole[i]);
        end
        for (int i = 1; i < 4; i++) begin
            refuse(0, 16'h0010 + i);
            refuse(1, 16'h0010 + i);
        end
        for (int s = 0; s < 15; s++) begin
            refuse(1, 16'h0010, s);
            refuse(1, 16'h0104, s);
        end
        // None of them changed a register
        expect_reg(regs.clk, 32'h0000_0002);
        expect_reg(regs.dev[0].trst, 32'h0050_0050);
        expect_reg(regs.ctrl, 32'h3E);
    endtask

endclass
