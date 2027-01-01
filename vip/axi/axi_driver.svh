// Pipelined AXI4 manager. An item is done for the sequencer when it is queued;
// the sequence waits for item.finished to see the response.
class axi_driver extends uvm_driver #(axi_item);

    `uvm_component_utils(axi_driver)

    virtual axi_if vif;
    axi_cfg        cfg;

    protected axi_item aw_q[$], w_q[$], ar_q[$];   // waiting for their channel
    protected axi_item b_q[$], r_q[$];             // waiting for the response
    protected int      aw_sent, w_started;         // bursts since reset
    protected int      wr_open, rd_open;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("AXI_DRV", "virtual interface not set")
        if (!uvm_config_db #(axi_cfg)::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI_DRV", "configuration not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        fork
            get_items();
            drive_bus();
        join
    endtask

    // In its own process, so that a reset does not stop get_items()
    task drive_bus();
        forever begin
            clear();
            wait (vif.rst_n === 1'b1);
            @(vif.drv_cb);
            fork
                send_aw();
                send_w();
                send_ar();
                receive_b();
                receive_r();
                @(negedge vif.rst_n);
            join_any
            disable fork;
        end
    endtask

    function bit idle();
        return wr_open == 0 && rd_open == 0;
    endfunction

    task get_items();
        forever begin
            seq_item_port.get_next_item(req);
            if (req.write)
                wait (wr_open < cfg.max_outstanding);
            else
                wait (rd_open < cfg.max_outstanding);
            req.finished   = 1'b0;
            req.aborted    = 1'b0;
            req.start_time = $realtime;
            if (req.write) begin
                wr_open++;
                req.resp = new[1];
                aw_q.push_back(req);
                w_q.push_back(req);
                b_q.push_back(req);
            end else begin
                rd_open++;
                req.data = new[0];
                req.resp = new[0];
                ar_q.push_back(req);
                r_q.push_back(req);
            end
            seq_item_port.item_done();
        end
    endtask

    function void clear();
        vif.awvalid <= 1'b0;
        vif.wvalid  <= 1'b0;
        vif.arvalid <= 1'b0;
        vif.bready  <= 1'b0;
        vif.rready  <= 1'b0;
        vif.awid    <= '0;
        vif.awaddr  <= '0;
        vif.awlen   <= '0;
        vif.awsize  <= '0;
        vif.awburst <= '0;
        vif.wdata   <= '0;
        vif.wstrb   <= '0;
        vif.wlast   <= '0;
        vif.arid    <= '0;
        vif.araddr  <= '0;
        vif.arlen   <= '0;
        vif.arsize  <= '0;
        vif.arburst <= '0;
        foreach (b_q[i]) abort(b_q[i]);
        foreach (r_q[i]) abort(r_q[i]);
        aw_q.delete();
        w_q.delete();
        ar_q.delete();
        b_q.delete();
        r_q.delete();
        {aw_sent, w_started, wr_open, rd_open} = '0;
    endfunction

    function void abort(axi_item item);
        item.aborted  = 1'b1;
        item.finished = 1'b1;
    endfunction

    task send_aw();
        axi_item item;
        forever begin
            while (aw_q.size() == 0) @(vif.drv_cb);
            item = aw_q.pop_front();
            repeat (item.delay) @(vif.drv_cb);
            vif.drv_cb.awvalid <= 1'b1;
            vif.drv_cb.awid    <= item.id;
            vif.drv_cb.awaddr  <= item.addr;
            vif.drv_cb.awlen   <= item.len;
            vif.drv_cb.awsize  <= item.size;
            vif.drv_cb.awburst <= item.burst;
            do @(vif.drv_cb); while (vif.drv_cb.awready !== 1'b1);
            vif.drv_cb.awvalid <= 1'b0;
            aw_sent++;
        end
    endtask

    task send_w();
        axi_item item;
        forever begin
            while (w_q.size() == 0 || (!cfg.w_early && aw_sent <= w_started)) @(vif.drv_cb);
            item = w_q.pop_front();
            w_started++;
            foreach (item.data[i]) begin
                while ($urandom_range(99) >= cfg.w_percent) @(vif.drv_cb);
                vif.drv_cb.wvalid <= 1'b1;
                vif.drv_cb.wdata  <= item.data[i];
                vif.drv_cb.wstrb  <= item.strb[i];
                vif.drv_cb.wlast  <= (i == item.len);
                do @(vif.drv_cb); while (vif.drv_cb.wready !== 1'b1);
                vif.drv_cb.wvalid <= 1'b0;
            end
        end
    endtask

    task send_ar();
        axi_item item;
        forever begin
            while (ar_q.size() == 0) @(vif.drv_cb);
            item = ar_q.pop_front();
            repeat (item.delay) @(vif.drv_cb);
            vif.drv_cb.arvalid <= 1'b1;
            vif.drv_cb.arid    <= item.id;
            vif.drv_cb.araddr  <= item.addr;
            vif.drv_cb.arlen   <= item.len;
            vif.drv_cb.arsize  <= item.size;
            vif.drv_cb.arburst <= item.burst;
            do @(vif.drv_cb); while (vif.drv_cb.arready !== 1'b1);
            vif.drv_cb.arvalid <= 1'b0;
        end
    endtask

    task receive_b();
        bit ready = 1'b0;
        int found[$];
        forever begin
            if (ready && vif.drv_cb.bvalid === 1'b1) begin
                found = b_q.find_first_index(x) with (x.id == vif.drv_cb.bid);
                if (found.size() == 0)
                    `uvm_error("AXI_DRV", $sformatf("B with ID %0d without a write", vif.drv_cb.bid))
                else begin
                    b_q[found[0]].resp[0] = axi_resp_e'(vif.drv_cb.bresp);
                    finish(b_q[found[0]]);
                    b_q.delete(found[0]);
                    wr_open--;
                end
            end
            ready = $urandom_range(99) < cfg.b_percent;
            vif.drv_cb.bready <= ready;
            @(vif.drv_cb);
        end
    endtask

    task receive_r();
        bit      ready = 1'b0;
        int      found[$];
        axi_item item;
        forever begin
            if (ready && vif.drv_cb.rvalid === 1'b1) begin
                found = r_q.find_first_index(x) with (x.id == vif.drv_cb.rid);
                if (found.size() == 0)
                    `uvm_error("AXI_DRV", $sformatf("R with ID %0d without a read", vif.drv_cb.rid))
                else begin
                    item = r_q[found[0]];
                    item.data = {item.data, vif.drv_cb.rdata};
                    item.resp = {item.resp, axi_resp_e'(vif.drv_cb.rresp)};
                    if (vif.drv_cb.rlast) begin
                        finish(item);
                        r_q.delete(found[0]);
                        rd_open--;
                    end
                end
            end
            ready = $urandom_range(99) < cfg.r_percent;
            vif.drv_cb.rready <= ready;
            @(vif.drv_cb);
        end
    endtask

    function void finish(axi_item item);
        item.end_time = $realtime;
        item.finished = 1'b1;
    endfunction

endclass
