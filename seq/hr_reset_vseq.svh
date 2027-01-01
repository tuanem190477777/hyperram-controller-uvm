// Resets, power loss and disable during traffic
class hr_reset_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_reset_vseq)

    function new(string name = "hr_reset_vseq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] v;
        reset_all();
        p_sequencer.axi.set_fast();

        // Core reset
        repeat (12) begin
            start_up();
            random_traffic(6);
            #($urandom_range(1500) * 1ns);
            reset_all();
        end
        expect_reg(regs.dev[0].trst, 32'h0050_0050, '1, "after the reset");

        // APB reset: the registers and the traffic are in the core domain and continue
        start_up();
        repeat (6) begin
            random_traffic(5);
            p_sequencer.ctrl.rst_n_apb = 1'b0;
            #($urandom_range(300, 30) * 1ns);
            p_sequencer.ctrl.rst_n_apb = 1'b1;
            #50ns;
            expect_reg(regs.ctrl, ctrl_value(1), '1, "after the APB reset");
            expect_reg(regs.dev[0].trst, {setup.t_rh[0], setup.t_rp[0]}, '1, "after the APB reset");
            wait_idle();
        end

        // Disable: accepted requests end, the others wait for the next start
        repeat (8) begin
            random_traffic(6);
            #($urandom_range(800) * 1ns);
            stop();
            #300ns;
            start_up();
            wait_idle();
        end

        // Power loss
        repeat (4) begin
            write_reg(regs.irq_raw, '1);
            random_traffic(6);
            #($urandom_range(600) * 1ns);
            p_sequencer.ctrl.pwr_good = 1'b0;
            #50ns;
            if (p_sequencer.hb.rst_n !== 1'b0)
                `uvm_error("VSEQ", "RESET# is high without power")
            expect_reg(regs.sts, 0, 32'h62, "without power");
            expect_events(1 << PWR_LOST, "power loss", 1 << PWR_LOST);
            #500ns;
            reset_all();
            start_up();
            write_read(32'h100, 7, 2, AXI_INCR);
            wait_idle();
        end
        stop();
        write_reg(regs.irq_raw, '1);
    endtask

endclass
