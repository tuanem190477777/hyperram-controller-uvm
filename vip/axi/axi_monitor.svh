class axi_monitor extends uvm_monitor;

    `uvm_component_utils(axi_monitor)

    virtual axi_if                 vif;
    uvm_analysis_port #(axi_event) ap;

    protected longint      cycle;
    protected int unsigned waits[5];

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("AXI_MON", "virtual interface not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        forever begin
            @(vif.mon_cb);
            cycle++;
            if (vif.rst_n !== 1'b1) begin
                waits = '{default: 0};
                continue;
            end
            // Responses first: they belong to requests of earlier clocks
            if (handshake(CH_B,  vif.mon_cb.bvalid,  vif.mon_cb.bready))  send(CH_B);
            if (handshake(CH_R,  vif.mon_cb.rvalid,  vif.mon_cb.rready))  send(CH_R);
            if (handshake(CH_AW, vif.mon_cb.awvalid, vif.mon_cb.awready)) send(CH_AW);
            if (handshake(CH_W,  vif.mon_cb.wvalid,  vif.mon_cb.wready))  send(CH_W);
            if (handshake(CH_AR, vif.mon_cb.arvalid, vif.mon_cb.arready)) send(CH_AR);
        end
    endtask

    function bit handshake(axi_channel_e channel, logic valid, logic ready);
        if (valid !== 1'b1)
            return 1'b0;
        if (ready === 1'b1)
            return 1'b1;
        waits[channel]++;
        return 1'b0;
    endfunction

    function void send(axi_channel_e channel);
        axi_event e = axi_event::type_id::create("e");
        e.channel = channel;
        e.cycle   = cycle;
        e.waits   = waits[channel];
        waits[channel] = 0;
        case (channel)
            CH_AW: begin
                e.id    = vif.mon_cb.awid;
                e.addr  = vif.mon_cb.awaddr;
                e.len   = vif.mon_cb.awlen;
                e.size  = vif.mon_cb.awsize;
                e.burst = vif.mon_cb.awburst;
            end
            CH_W: begin
                e.data = vif.mon_cb.wdata;
                e.strb = vif.mon_cb.wstrb;
                e.last = vif.mon_cb.wlast;
            end
            CH_B: begin
                e.id   = vif.mon_cb.bid;
                e.resp = axi_resp_e'(vif.mon_cb.bresp);
            end
            CH_AR: begin
                e.id    = vif.mon_cb.arid;
                e.addr  = vif.mon_cb.araddr;
                e.len   = vif.mon_cb.arlen;
                e.size  = vif.mon_cb.arsize;
                e.burst = vif.mon_cb.arburst;
            end
            CH_R: begin
                e.id   = vif.mon_cb.rid;
                e.data = vif.mon_cb.rdata;
                e.resp = axi_resp_e'(vif.mon_cb.rresp);
                e.last = vif.mon_cb.rlast;
            end
        endcase
        `uvm_info("AXI_MON", e.convert2string(), UVM_HIGH)
        ap.write(e);
    endfunction

endclass
