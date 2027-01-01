// Arbitration, read after write, merging and posted writes
class hr_order_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_order_vseq)

    function new(string name = "hr_order_vseq");
        super.new(name);
    endfunction

    virtual task body();
        reset_all();
        p_sequencer.axi.set_fast();
        foreach (p_sequencer.dev_cfg[i])
            p_sequencer.dev_cfg[i].refresh_percent = 0;

        for (int mode = 0; mode < 3; mode++) begin
            arbitration(mode);
            if (mode != 0)
                bounded(mode);
            hazards(mode);
        end
        for (int merge = 0; merge < 2; merge++) begin
            merging(merge, 0);
            merging(merge, 1);
        end
        posted();
        stop();
        foreach (p_sequencer.dev_cfg[i])
            p_sequencer.dev_cfg[i].refresh_percent = 30;
    endtask

    // A long read keeps the bus busy while three reads and four writes arrive
    task arbitration(int mode);
        string order    = "";
        string expected = (mode == 0) ? "RWRWRWRW" : (mode == 1) ? "RRRRWWWW" : "RWWWWRRR";
        setup.set_fast();
        setup.arb_mode = mode;
        restart();
        p_sequencer.log.delete();
        send(make_item(0, 32'h8000, 128 / cfg.axi_bytes - 1));
        for (int i = 0; i < 4; i++) begin
            send(make_item(1, 32'h9000 + 32'h100 * i, 32 / cfg.axi_bytes - 1));
            if (i < 3)
                send(make_item(0, 32'hA000 + 32'h100 * i, 32 / cfg.axi_bytes - 1));
        end
        wait_idle();
        foreach (p_sequencer.log[i])
            order = {order, p_sequencer.log[i].read ? "R" : "W"};
        if (order != expected)
            `uvm_error("VSEQ", $sformatf("arbitration mode %0d: order %s, expected %s", mode, order, expected))
    endtask

    // The other direction must be served after at most eight accesses
    task bounded(int mode);
        bit favour = (mode == 1);
        int first  = -1;
        p_sequencer.log.delete();
        // Keeps the bus busy until the others are waiting
        send(make_item(0, 32'h8000, 128 / cfg.axi_bytes - 1));
        send(make_item(favour, 32'h9000, 32 / cfg.axi_bytes - 1));
        for (int i = 0; i < 24; i++)
            send(make_item(!favour, 32'hB000 + 32'h40 * i, 32 / cfg.axi_bytes - 1));
        wait_idle();
        foreach (p_sequencer.log[i])
            if (i > 0 && first < 0 && p_sequencer.log[i].read != favour)
                first = i;
        if (first < 0 || first > 9)
            `uvm_error("VSEQ", $sformatf("arbitration mode %0d: the other direction waited for %0d accesses", mode, first))
        else if (first < 7)
            `uvm_error("VSEQ", $sformatf("arbitration mode %0d: no priority, served after %0d accesses", mode, first))
    endtask

    // Reads that overlap a waiting write, and reads that do not
    task hazards(int mode);
        for (int i = 0; i < 12; i++) begin
            bit [31:0] base = 32'hC000 + 32'h200 * i;
            send(make_item(1, base, 64 / cfg.axi_bytes - 1));
            send(make_item(1, base + 32'h20, 3, 2));
            send(make_item(0, base + 4 * i, 0, 2, AXI_INCR, STRB_FULL, 1));
            send(make_item(0, base + 32'h100, 3, 2, AXI_INCR, STRB_FULL, 2));
            send(make_item(0, base + 32'h3C, 1, 2, AXI_INCR, STRB_FULL, 3));
            send(make_item(1, base + 32'h3C, 1, 0));
        end
        wait_idle();
    endtask

    task merging(bit merge, bit write);
        int n = 8;
        setup.set_fast();
        setup.merge_en = merge;
        foreach (setup.t_csm[i])
            setup.t_csm[i] = 800;
        restart();
        p_sequencer.log.delete();
        for (int i = 0; i < n; i++)
            send(make_item(write, 32'hE000 + 32 * i, 32 / cfg.axi_bytes - 1));
        wait_idle();
        if (merge ? p_sequencer.log.size() > n / 2 : p_sequencer.log.size() != n)
            `uvm_error("VSEQ", $sformatf("merge_en = %0b: %0d %s used %0d bus accesses", merge, n,
                                         write ? "writes" : "reads", p_sequencer.log.size()))
    endtask

    task posted();
        axi_item item;
        for (int mode = 0; mode < 2; mode++) begin
            setup.set_fast();
            setup.wr_posted = mode;
            restart();
            repeat (5) begin
                item = make_item(1, 32'hF000 + 64 * $urandom_range(15), 64 / cfg.axi_bytes - 1);
                p_sequencer.log.delete();
                run_item(item);
                if (p_sequencer.log.size() != (mode ? 0 : 1))
                    `uvm_error("VSEQ", $sformatf("wr_posted = %0d: B after %0d bus accesses", mode, p_sequencer.log.size()))
                if (mode && p_sequencer.ctrl.idle !== 1'b0)
                    `uvm_error("VSEQ", "idle with a posted write in the buffer")
                wait_idle();
            end
        end
    endtask

endclass
