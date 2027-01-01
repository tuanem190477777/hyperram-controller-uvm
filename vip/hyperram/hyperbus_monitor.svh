// Rebuilds the bus transactions from the pins. It follows CR0 on its own, so it does
// not depend on the device model.
class hyperbus_monitor extends uvm_monitor;

    `uvm_component_utils(hyperbus_monitor)

    virtual hyperbus_if               vif;
    uvm_analysis_port #(hyperbus_txn) ap;
    int                               dq_w = 8;

    protected bit [15:0] cr0[2];

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap  = new("ap", this);
        cr0 = '{default: CR0_RESET};
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual hyperbus_if)::get(this, "", "vif", vif))
            `uvm_fatal("HB_MON", "virtual interface not set")
        void'(uvm_config_db #(int)::get(this, "", "dq_w", dq_w));
    endfunction

    virtual task run_phase(uvm_phase phase);
        fork
            watch_reset();
            watch_bus(0);
            watch_bus(1);
        join
    endtask

    task watch_reset();
        hyperbus_txn t;
        forever begin
            @(vif.rst_n);
            if (vif.rst_n === 1'b0)
                cr0 = '{default: CR0_RESET};
            t = hyperbus_txn::type_id::create("t");
            t.kind       = (vif.rst_n === 1'b1) ? HB_RESET_HIGH : HB_RESET_LOW;
            t.start_time = $realtime;
            ap.write(t);
        end
    endtask

    task watch_bus(int cs);
        hyperbus_txn t;
        forever begin
            @(negedge vif.cs_n[cs]);
            t = hyperbus_txn::type_id::create("t");
            t.kind       = HB_ACCESS;
            t.cs         = cs;
            t.start_time = $realtime;
            fork
                collect(t);
                @(posedge vif.cs_n[cs]);
                @(negedge vif.rst_n);
            join_any
            disable fork;
            finish(t);
        end
    endtask

    task collect(hyperbus_txn t);
        realtime last;
        realtime period;
        int      first_data;
        forever begin
            @(posedge vif.ck);
            t.clocks++;
            if (t.clocks == 1)
                t.first_clock = $realtime;
            else begin
                period = $realtime - last;
                if (t.clocks == 2 || period < t.period_min) t.period_min = period;
                if (t.clocks == 2 || period > t.period_max) t.period_max = period;
            end
            last = $realtime;

            if (t.clocks <= 3) begin
                t.ca[47 - 16 * (t.clocks - 1) -: 8] = vif.dq[7:0];
                if (t.clocks == 3)
                    t.twice = vif.rwds[0];
                @(negedge vif.ck);
                t.ca[39 - 16 * (t.clocks - 1) -: 8] = vif.dq[7:0];
                if (t.clocks == 2)
                    t.ca1_end = $realtime;
                if (t.clocks == 3) begin
                    decode(t);
                    first_data = 3 + t.latency + (t.latency == 0);
                end
            end else if (!t.read && t.clocks >= first_data) begin
                if (t.register) begin
                    t.reg_data[15:8] = vif.dq[7:0];
                    @(negedge vif.ck);
                    t.reg_data[7:0] = vif.dq[7:0];
                end else begin
                    add_beat(t, t.clocks - first_data, 0);
                    @(negedge vif.ck);
                    add_beat(t, t.clocks - first_data, 1);
                end
                t.units++;
            end
        end
    endtask

    function void decode(hyperbus_txn t);
        t.read       = t.ca[47];
        t.register   = t.ca[46];
        t.linear     = t.ca[45];
        t.word_addr  = {t.ca[44:16], t.ca[2:0]};
        t.twice      = t.twice || cr0[t.cs][3];
        t.latency    = latency_of(cr0[t.cs]) * (t.twice ? 2 : 1);
        t.wrap_bytes = t.linear ? 0 : wrap_bytes_of(cr0[t.cs][1:0], dq_w);
        if (t.register && !t.read)
            t.latency = 0;
    endfunction

    function void add_beat(hyperbus_txn t, int unit, bit second);
        hyperbus_byte_t b;
        for (int i = 0; i < dq_w / 8; i++) begin
            b.addr = unit_addr(t, unit) + second * (dq_w / 8) + i;
            if (!t.read) begin
                b.data   = vif.dq[8*i +: 8];
                b.masked = vif.rwds[i];
            end
            t.bytes.push_back(b);
        end
    endfunction

    function bit [31:0] unit_addr(hyperbus_txn t, int unit);
        bit [31:0] start = t.word_addr * (dq_w / 4);
        bit [31:0] addr  = start + unit * (dq_w / 4);
        if (!t.linear)
            addr = (start & ~(t.wrap_bytes - 1)) | (addr & (t.wrap_bytes - 1));
        return addr;
    endfunction

    function void finish(hyperbus_txn t);
        t.end_time = $realtime;
        if (t.clocks >= 3 && t.read) begin
            // The last clock of a read only gives the device time for its last data
            t.units = t.clocks - (2 + t.latency) - 1;
            if (t.units < 0)
                t.units = 0;
            if (!t.register)
                for (int i = 0; i < t.units; i++) begin
                    add_beat(t, i, 0);
                    add_beat(t, i, 1);
                end
        end
        if (t.register && !t.read && t.units == 1 && t.word_addr == ADDR_CR0)
            cr0[t.cs] = t.reg_data;
        `uvm_info("HB_MON", t.convert2string(), UVM_HIGH)
        ap.write(t);
    endfunction

endclass
