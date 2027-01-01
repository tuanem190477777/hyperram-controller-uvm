// Follows every byte from AXI to the device and back.
//
// Each accepted write beat adds a version to the history of its bytes. The bus must
// carry the same bytes, in order, once. A read may return the newest version that was
// accepted before its address, or a later one, but never an older one.
class hr_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(hr_scoreboard)

    typedef struct {
        int       seq;     // number of the write request
        bit [7:0] data;
        bit       done;    // seen on the bus
    } version_t;

    typedef struct {
        axi_event  req;
        int        seq;        // writes: own number, reads: last write that must be visible
        axi_resp_e resp;       // expected response
        int        beat;
        bit        data_end;
        int        bytes_left; // writes: bytes that the bus has not carried
        bit        lost;       // the device was reset, the result is not defined
    } request_t;

    uvm_analysis_imp_axi #(axi_event, hr_scoreboard)   axi_imp;
    uvm_analysis_imp_hb #(hyperbus_txn, hr_scoreboard) hb_imp;

    hr_env_cfg      cfg;
    hr_reg_block    regs;
    hyperram_device device[];
    virtual ctrl_if vif;

    bit allow_slverr;      // a device fault is expected
    bit ignore_read_data;  // extra strobes: the data are not defined

    // Expected content of the error registers
    int        decerr_count, slverr_count;
    bit [31:0] err_addr[2];
    bit [3:0]  err_id[2];
    bit [1:0]  err_resp[2];

    int reads, writes, read_beats, bus_accesses, hazards, max_rd_open, max_wr_open;

    protected version_t hist[bit [31:0]][$];
    protected request_t wr_q[$], rd_q[$];
    protected int       need[2][bit [31:0]];      // units to transfer, [0] write, [1] read
    protected int       wrap_need[2][bit [31:0]]; // start of requests that must be wrapped
    protected bit [31:0] wrap_next[2];            // next address after a split
    protected int       wr_seq;
    protected longint   aw_cycle;

    protected bit      in_reset;
    protected realtime reset_high;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        axi_imp = new("axi_imp", this);
        hb_imp  = new("hb_imp", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(hr_env_cfg)::get(this, "", "env_cfg", cfg))
            `uvm_fatal("SB", "configuration not set")
        if (!uvm_config_db #(virtual ctrl_if)::get(this, "", "ctrl_vif", vif))
            `uvm_fatal("SB", "virtual interface not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        forever begin
            @(negedge vif.rst_n_core);
            wr_q.delete();
            rd_q.delete();
            {decerr_count, slverr_count} = '0;
            err_resp = '{default: '0};
        end
    endtask

    // ---------------------------------------------------------------- AXI side

    virtual function void write_axi(axi_event e);
        case (e.channel)
            CH_AW: accept(e, 1'b0);
            CH_AR: accept(e, 1'b1);
            CH_W:  write_data(e);
            CH_B:  write_response(e);
            CH_R:  read_data(e);
        endcase
    endfunction

    function void accept(axi_event e, bit read);
        request_t r;
        r.req  = e;
        r.resp = expected_resp(e);
        if (r.resp != RESP_OKAY) begin
            if (r.resp == RESP_DECERR) decerr_count++;
            else                       slverr_count++;
            err_addr[read] = e.addr;
            err_id[read]   = e.id;
            err_resp[read] = r.resp;
        end else if (in_reset && !vif.pwr_good)
            r.lost = 1'b1;       // accepted in the clocks in which the power goes away
        else
            plan_access(e, read);

        if (read) begin
            reads++;
            // A write of the same clock is not "accepted before"
            r.seq = (aw_cycle == e.cycle) ? wr_seq - 1 : wr_seq;
            if (r.resp == RESP_OKAY && overlaps_write(e))
                hazards++;
            rd_q.push_back(r);
            if (rd_q.size() > max_rd_open) max_rd_open = rd_q.size();
            if (rd_q.size() > 4)
                `uvm_error("SB", "more than four reads accepted")
        end else begin
            writes++;
            wr_seq++;
            aw_cycle = e.cycle;
            r.seq    = wr_seq;
            wr_q.push_back(r);
            if (wr_q.size() > max_wr_open) max_wr_open = wr_q.size();
            if (wr_q.size() > 4)
                `uvm_error("SB", "more than four writes accepted")
        end
    endfunction

    function axi_resp_e expected_resp(axi_event e);
        bit [32:0] last;
        bit [32:0] size  = 33'd1 << e.size;
        bit [32:0] bytes = size * (e.len + 1);
        case (e.burst)
            AXI_FIXED: last = (e.addr & ~(size - 1)) + size - 1;
            AXI_WRAP:  last = (e.addr & ~(bytes - 1)) + bytes - 1;
            default:   last = (e.addr & ~(size - 1)) + bytes - 1;
        endcase
        if (last >= cfg.aperture())
            return RESP_DECERR;
        return (e.burst == AXI_FIXED) ? RESP_SLVERR : RESP_OKAY;
    endfunction

    // Units of the bus that the request needs, and whether it must be a wrapped burst
    function void plan_access(axi_event e, bit read);
        bit [31:0] unit_mask = ~(cfg.unit_bytes() - 1);
        bit [31:0] units[bit [31:0]];
        bit [31:0] a, first, last;
        bit        wrapped = 1'b0;
        int        bytes = (e.len + 1) << e.size;
        int        cs    = e.addr / cfg.mem_bytes;
        int        group = wrap_bytes_of(regs.dev[cs].cfg.blen.get_mirrored_value(), cfg.dq_w);

        for (int i = 0; i <= e.len; i++) begin
            a     = axi_beat_addr(e.addr, e.len, e.size, e.burst, i);
            // The part after the wrap is a second burst, which may use the same unit again
            if (i != 0 && a < e.addr) begin
                if (!wrapped)
                    add_need(read, units);
                wrapped = 1'b1;
            end
            first = a & unit_mask;
            last  = ((a >> e.size) << e.size) + (1 << e.size) - 1;
            for (bit [31:0] u = first; u <= last; u += cfg.unit_bytes())
                units[u] = 1;
        end
        add_need(read, units);
        if (e.burst == AXI_WRAP && bytes == group && (e.addr & ~unit_mask) == 0)
            wrap_need[read][e.addr]++;
    endfunction

    function void add_need(bit read, ref bit [31:0] units[bit [31:0]]);
        foreach (units[u])
            need[read][u]++;
        units.delete();
    endfunction

    function bit overlaps_write(axi_event e);
        bit [31:0] r_first = e.addr & ~32'((1 << e.size) - 1);
        bit [31:0] r_last  = r_first + ((e.len + 1) << e.size) - 1;
        bit [31:0] w_first;
        foreach (wr_q[i]) begin
            w_first = wr_q[i].req.addr;
            if (w_first <= r_last && w_first + ((wr_q[i].req.len + 1) << wr_q[i].req.size) > r_first)
                return 1'b1;
        end
        return 1'b0;
    endfunction

    function void write_data(axi_event e);
        bit [31:0] base;
        foreach (wr_q[i]) begin
            if (wr_q[i].data_end)
                continue;
            if (e.last != (wr_q[i].beat == wr_q[i].req.len))
                `uvm_error("SB", "WLAST at the wrong beat")
            if (wr_q[i].resp == RESP_OKAY && !wr_q[i].lost) begin
                base = axi_beat_addr(wr_q[i].req.addr, wr_q[i].req.len, wr_q[i].req.size,
                                     wr_q[i].req.burst, wr_q[i].beat) & ~(cfg.axi_bytes - 1);
                for (int b = 0; b < cfg.axi_bytes; b++)
                    if (e.strb[b]) begin
                        hist[base + b].push_back('{wr_q[i].seq, e.data[8*b +: 8], 1'b0});
                        wr_q[i].bytes_left++;
                    end
            end
            wr_q[i].beat++;
            wr_q[i].data_end = e.last;
            return;
        end
        `uvm_error("SB", "write data accepted before their address")
    endfunction

    function void write_response(axi_event e);
        foreach (wr_q[i]) begin
            if (wr_q[i].req.id != e.id)
                continue;
            if (!wr_q[i].data_end)
                `uvm_error("SB", "B before the last write data")
            if (e.resp != wr_q[i].resp) begin
                if (e.resp == RESP_SLVERR && wr_q[i].resp == RESP_OKAY && (allow_slverr || wr_q[i].lost))
                    drop_write(wr_q[i].seq);
                else
                    `uvm_error("SB", $sformatf("B is %s, expected %s: %s", e.resp.name(),
                                               wr_q[i].resp.name(), wr_q[i].req.convert2string()))
            end else if (wr_q[i].bytes_left != 0 && !wr_q[i].lost &&
                         !regs.ctrl.wr_posted.get_mirrored_value())
                `uvm_error("SB", {"B before the data are in the device: ", wr_q[i].req.convert2string()})
            wr_q.delete(i);
            return;
        end
        `uvm_error("SB", $sformatf("B with ID %0d without a write", e.id))
    endfunction

    function void read_data(axi_event e);
        bit [31:0] a;
        bit [7:0]  lanes;
        foreach (rd_q[i]) begin
            if (rd_q[i].req.id != e.id)
                continue;
            read_beats++;
            if (e.last != (rd_q[i].beat == rd_q[i].req.len))
                `uvm_error("SB", "RLAST at the wrong beat")
            a = axi_beat_addr(rd_q[i].req.addr, rd_q[i].req.len, rd_q[i].req.size,
                              rd_q[i].req.burst, rd_q[i].beat);
            if (e.resp != rd_q[i].resp) begin
                if (!(e.resp == RESP_SLVERR && rd_q[i].resp == RESP_OKAY && (allow_slverr || rd_q[i].lost)))
                    `uvm_error("SB", $sformatf("R is %s, expected %s: %s", e.resp.name(),
                                               rd_q[i].resp.name(), rd_q[i].req.convert2string()))
            end else if (e.resp == RESP_OKAY && !rd_q[i].lost && !ignore_read_data) begin
                lanes = axi_lanes(a, rd_q[i].req.size, cfg.axi_bytes);
                for (int b = 0; b < cfg.axi_bytes; b++)
                    if (lanes[b])
                        check_byte((a & ~(cfg.axi_bytes - 1)) + b, e.data[8*b +: 8], rd_q[i].seq);
            end
            rd_q[i].beat++;
            if (e.last)
                rd_q.delete(i);
            return;
        end
        `uvm_error("SB", $sformatf("R with ID %0d without a read", e.id))
    endfunction

    function void check_byte(bit [31:0] addr, logic [7:0] data, int seq);
        bit [7:0] oldest = default_byte(addr / cfg.mem_bytes, addr % cfg.mem_bytes);
        bit       found  = 1'b0;
        if (hist.exists(addr))
            foreach (hist[addr][i])
                if (hist[addr][i].seq <= seq)
                    oldest = hist[addr][i].data;
                else if (hist[addr][i].data === data)
                    found = 1'b1;
        if (!found && data !== oldest)
            `uvm_error("SB", $sformatf("read %08h: %02h, expected %02h", addr, data, oldest))
    endfunction

    // ----------------------------------------------------------- HyperBus side

    virtual function void write_hb(hyperbus_txn t);
        bit [31:0] base = t.cs * cfg.mem_bytes;
        case (t.kind)
            HB_RESET_LOW: begin
                in_reset = 1'b1;
                memory_lost();
            end
            HB_RESET_HIGH: begin
                in_reset   = 1'b0;
                reset_high = t.start_time;
            end
            HB_ACCESS:
                if (!in_reset && t.start_time >= reset_high && !t.register && t.clocks >= 3) begin
                    bus_accesses++;
                    check_shape(t, base);
                    foreach (t.bytes[i])
                        if (!t.read && !t.bytes[i].masked)
                            commit(base + t.bytes[i].addr, t.bytes[i].data);
                end
        endcase
    endfunction

    function void commit(bit [31:0] addr, bit [7:0] data);
        int seq;
        if (hist.exists(addr))
            foreach (hist[addr][i])
                if (!hist[addr][i].done) begin
                    if (hist[addr][i].data !== data)
                        `uvm_error("SB", $sformatf("bus writes %02h to %08h, expected %02h", data, addr,
                                                   hist[addr][i].data))
                    hist[addr][i].done = 1'b1;
                    seq = hist[addr][i].seq;
                    foreach (wr_q[k])
                        if (wr_q[k].seq == seq)
                            wr_q[k].bytes_left--;
                    // Older versions are only needed by reads that are still open
                    if (rd_q.size() == 0)
                        while (hist[addr].size() > 1 && hist[addr][1].done)
                            void'(hist[addr].pop_front());
                    return;
                end
        `uvm_error("SB", $sformatf("bus writes %02h to %08h, but AXI did not", data, addr))
    endfunction

    function void check_shape(hyperbus_txn t, bit [31:0] base);
        int        unit  = cfg.unit_bytes();
        bit [31:0] start = base + t.word_addr * unit;
        bit [31:0] last  = start + t.units * unit - 1;
        bit        over  = 1'b0;
        string     name  = t.convert2string();

        if (t.units == 0)
            return;
        for (int i = 0; i < t.bytes.size(); i += unit) begin
            bit [31:0] a = base + t.bytes[i].addr;
            if (!need[t.read].exists(a) || need[t.read][a] == 0)
                over = 1'b1;
            else begin
                need[t.read][a]--;
                if (need[t.read][a] == 0)
                    need[t.read].delete(a);
            end
        end
        if (over)
            `uvm_error("SB", {"bus access that no request needs: ", name})

        if (t.linear) begin
            if (last / cfg.mem_bytes != t.cs)
                `uvm_error("SB", {"burst over the end of the chip select: ", name})
            if (!regs.ctrl.merge_en.get_mirrored_value()) begin
                if (start / cfg.page_bytes != last / cfg.page_bytes)
                    `uvm_error("SB", {"burst over the end of the page: ", name})
                if (t.units * unit > cfg.segment_bytes)
                    `uvm_error("SB", {"burst longer than half of the buffer: ", name})
            end
        end else begin
            if (wrap_need[t.read].exists(start)) begin
                wrap_need[t.read][start]--;
                if (wrap_need[t.read][start] == 0)
                    wrap_need[t.read].delete(start);
            end else if (start != wrap_next[t.read])
                `uvm_error("SB", {"wrapped burst without a matching request: ", name})
            wrap_next[t.read] = (start & ~(t.wrap_bytes - 1)) |
                                ((start + t.units * unit) & (t.wrap_bytes - 1));
        end
    endfunction

    // ------------------------------------------------------ Lost work and resets

    function void memory_lost();
        hist.delete();
        for (int i = 0; i < 2; i++) begin
            need[i].delete();
            wrap_need[i].delete();
        end
        foreach (wr_q[i]) begin
            wr_q[i].lost       = 1'b1;
            wr_q[i].bytes_left = 0;
        end
        foreach (rd_q[i])
            rd_q[i].lost = 1'b1;
    endfunction

    function void drop_write(int seq);
        foreach (hist[a])
            for (int i = hist[a].size() - 1; i >= 0; i--)
                if (hist[a][i].seq == seq && !hist[a][i].done)
                    hist[a].delete(i);
    endfunction

    // After a fault: forget what the design gave up. Only the bus defines the memory.
    function void resync();
        if (wr_q.size() != 0 || rd_q.size() != 0)
            `uvm_error("SB", "requests without a response after the recovery")
        foreach (hist[a])
            for (int i = hist[a].size() - 1; i >= 0; i--)
                if (!hist[a][i].done)
                    hist[a].delete(i);
        for (int i = 0; i < 2; i++) begin
            need[i].delete();
            wrap_need[i].delete();
        end
        allow_slverr     = 1'b0;
        ignore_read_data = 1'b0;
    endfunction

    function int open_reads();
        return rd_q.size();
    endfunction

    function int open_writes();
        return wr_q.size();
    endfunction

    function bit idle();
        return wr_q.size() == 0 && rd_q.size() == 0;
    endfunction

    // All accepted work must be on the bus and in the device.
    function void check_complete();
        int waiting = 0;
        if (!idle())
            `uvm_error("SB", $sformatf("%0d writes and %0d reads are not finished", wr_q.size(), rd_q.size()))
        foreach (hist[a])
            if (hist[a].size() != 0) begin
                if (!hist[a][$].done)
                    waiting++;
                else if (device[a / cfg.mem_bytes].peek(a % cfg.mem_bytes) !== hist[a][$].data)
                    `uvm_error("SB", $sformatf("device holds %02h at %08h, expected %02h",
                                               device[a / cfg.mem_bytes].peek(a % cfg.mem_bytes), a, hist[a][$].data))
            end
        if (waiting != 0)
            `uvm_error("SB", $sformatf("%0d written bytes never reached the device", waiting))
        if (need[1].num() != 0)
            `uvm_error("SB", $sformatf("%0d units were not read from the device", need[1].num()))
        if (wrap_need[0].num() != 0 || wrap_need[1].num() != 0)
            `uvm_error("SB", "a WRAP request did not use a wrapped burst")
    endfunction

    virtual function void check_phase(uvm_phase phase);
        super.check_phase(phase);
        check_complete();
    endfunction

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SB", $sformatf("writes %0d, reads %0d, read beats %0d, bus accesses %0d, hazards %0d",
                                  writes, reads, read_beats, bus_accesses, hazards), UVM_NONE)
    endfunction

endclass
