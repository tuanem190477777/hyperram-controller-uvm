// Random configuration and random traffic
class hr_random_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_random_vseq)

    int rounds = 24;
    int items  = 60;

    function new(string name = "hr_random_vseq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] v;
        reset_all();
        for (int i = 0; i < rounds; i++) begin
            random_setup();
            if (i % 4 == 0)
                p_sequencer.axi.set_fast();
            else
                p_sequencer.axi.set_random();
            if (i == 1) begin                    // a manager that is slow to take responses
                p_sequencer.axi.b_percent = 15;
                p_sequencer.axi.r_percent = 15;
            end
            start_up();
            fork
                random_traffic(items);
                repeat (items / 10) begin
                    #($urandom_range(2000) * 1ns);
                    read_reg(regs.sts, v);
                    if (v[9:7] > 4 || v[12:10] > 4)
                        `uvm_error("VSEQ", $sformatf("hr_sts = %08h: more than four open requests", v))
                end
            join
            wait_idle();
            p_sequencer.scoreboard.check_complete();
            expect_reg(regs.err_cnt, {16'(p_sequencer.scoreboard.slverr_count),
                                      16'(p_sequencer.scoreboard.decerr_count)}, '1, "random traffic");
            expect_events(0, "random traffic", ~((1 << INIT_OK) | (1 << DECERR) | (1 << SLVERR)));
            stop();
        end
        foreach (p_sequencer.dev_cfg[i])
            p_sequencer.dev_cfg[i].refresh_percent = 30;
    endtask

endclass
