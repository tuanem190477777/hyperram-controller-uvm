// HyperRAM model: command decoding, latency, wrapped bursts, write mask and registers.
// It knows nothing about the controller and only uses the bus.
class hyperram_device extends uvm_component;

    `uvm_component_utils(hyperram_device)

    virtual hyperbus_if vif;
    hyperram_cfg        cfg;

    bit [15:0] cr0, cr1;
    int        accesses;

    protected bit [7:0]  mem[bit [31:0]];
    protected bit [15:0] regs[bit [31:0]];

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual hyperbus_if)::get(this, "", "vif", vif))
            `uvm_fatal("HRAM", "virtual interface not set")
        if (!uvm_config_db #(hyperram_cfg)::get(this, "", "cfg", cfg))
            `uvm_fatal("HRAM", "configuration not set")
        reset();
    endfunction

    virtual task run_phase(uvm_phase phase);
        fork
            forever begin
                @(negedge vif.rst_n);
                reset();
            end
            serve();
        join
    endtask

    // RESET# also ends the refresh, so the content is lost
    function void reset();
        cr0 = CR0_RESET;
        cr1 = CR1_RESET;
        mem.delete();
        regs.delete();
    endfunction

    task serve();
        forever begin
            @(negedge vif.cs_n[cfg.cs]);
            if (vif.rst_n !== 1'b1)
                continue;                    // no reaction while RESET# is low
            accesses++;
            fork
                access();
                @(posedge vif.cs_n[cfg.cs]);
                @(negedge vif.rst_n);
            join_any
            disable fork;
            // Data that is still on its way must not appear after the end of the access
            vif.dev_dq_on[cfg.cs]   <= #(cfg.t_dsz * 1ps) 1'b0;
            vif.dev_dq_out[cfg.cs]  <= #((cfg.t_ckd + cfg.t_skew + 1) * 1ps) 1'b0;
            vif.dev_rwds_oe[cfg.cs] <= #(cfg.t_dsz * 1ps) 1'b0;
            if (vif.cs_n[cfg.cs] !== 1'b1)
                wait (vif.cs_n[cfg.cs] === 1'b1);
        end
    endtask

    task access();
        bit          twice = cr0[3] || ($urandom_range(99) < cfg.refresh_percent);
        logic [47:0] ca;
        bit   [31:0] addr;
        int          latency;

        vif.dev_rwds[cfg.cs]    <= #(cfg.t_dsv * 1ps) {2{twice}};
        vif.dev_rwds_oe[cfg.cs] <= #(cfg.t_dsv * 1ps) 1'b1;

        for (int i = 2; i >= 0; i--) begin
            @(posedge vif.ck);
            ca[16*i + 8 +: 8] = vif.dq[7:0];
            @(negedge vif.ck);
            ca[16*i +: 8] = vif.dq[7:0];
        end
        if ($isunknown(ca)) begin
            `uvm_error("HRAM", $sformatf("unknown command %012h", ca))
            return;
        end
        addr    = {ca[44:16], ca[2:0]};
        latency = latency_of(cr0) * (twice ? 2 : 1);

        if (ca[47]) begin
            vif.dev_rwds[cfg.cs] <= #1ns 2'b00;
            repeat (latency - 1) @(posedge vif.ck);
            send_data(ca[46], ca[45], addr);
        end else begin
            vif.dev_rwds_oe[cfg.cs] <= #1ns 1'b0;
            if (ca[46])
                write_register(addr);
            else begin
                repeat (latency - 1) @(posedge vif.ck);
                receive_data(ca[45], addr);
            end
        end
    endtask

    task write_register(bit [31:0] addr);
        logic [15:0] value;
        @(posedge vif.ck);
        value[15:8] = vif.dq[7:0];
        @(negedge vif.ck);
        value[7:0] = vif.dq[7:0];
        if ($isunknown(value))
            `uvm_error("HRAM", $sformatf("unknown data for register %0h", addr))
        case (addr)
            ADDR_CR0:           cr0 = value;
            ADDR_CR1:           cr1 = value;
            ADDR_ID0, ADDR_ID1: ;
            default:            regs[addr] = value;
        endcase
        forever begin
            @(posedge vif.ck);
            `uvm_error("HRAM", "more than one word in a register write")
        end
    endtask

    function bit [15:0] read_register(bit [31:0] addr);
        case (addr)
            ADDR_ID0: return cfg.id0;
            ADDR_ID1: return cfg.id1;
            ADDR_CR0: return cr0;
            ADDR_CR1: return cr1;
            default:  return regs.exists(addr) ? regs[addr] : 16'h0000;
        endcase
    endfunction

    task receive_data(bit linear, bit [31:0] addr);
        forever begin
            @(posedge vif.ck);
            write_beat(byte_addr(addr, 0));
            @(negedge vif.ck);
            write_beat(byte_addr(addr, 1));
            addr = next_addr(addr, linear);
        end
    endtask

    function void write_beat(bit [31:0] addr);
        for (int i = 0; i < cfg.dq_w / 8; i++) begin
            if ($isunknown(vif.rwds[i]))
                `uvm_error("HRAM", $sformatf("unknown write mask at %08h", addr + i))
            else if (vif.rwds[i] == 1'b0) begin
                if ($isunknown(vif.dq[8*i +: 8]))
                    `uvm_error("HRAM", $sformatf("unknown write data at %08h", addr + i))
                mem[addr + i] = vif.dq[8*i +: 8];
            end
        end
    endfunction

    task send_data(bit register, bit linear, bit [31:0] addr);
        int            units  = 0;
        device_fault_e fault  = DEV_OK;
        if (cfg.fault_count != 0 && (!register || cfg.fault_reg)) begin
            fault = cfg.fault;
            cfg.fault_count--;
        end
        vif.dev_dq_on[cfg.cs] <= 1'b1;
        forever begin
            @(posedge vif.ck);
            if (fault == DEV_MUTE || (fault == DEV_STOP && units >= cfg.fault_after))
                continue;
            if (fault == DEV_EXTRA && units == cfg.fault_after)
                extra_strobes();
            drive(register, addr, 0);
            @(negedge vif.ck);
            drive(register, addr, 1);
            units++;
            addr = next_addr(addr, linear);
        end
    endtask

    function void drive(bit register, bit [31:0] addr, bit second);
        bit   [15:0] value = read_register(addr);
        logic [15:0] beat  = '0;
        if (register)
            beat[7:0] = second ? value[7:0] : value[15:8];
        else
            for (int i = 0; i < cfg.dq_w / 8; i++)
                beat[8*i +: 8] = peek(byte_addr(addr, second) + i);
        vif.dev_dq_out[cfg.cs] <= #((cfg.t_ckd + cfg.t_skew) * 1ps) 1'b1;
        vif.dev_dq[cfg.cs]     <= #((cfg.t_ckd + cfg.t_skew) * 1ps) beat;
        vif.dev_rwds[cfg.cs]   <= #(cfg.t_ckd * 1ps) {2{~second}};
    endfunction

    // Much faster than the bus clock, so that the capture logic cannot follow
    task extra_strobes();
        for (int i = 0; i < 10; i++) begin
            vif.dev_rwds[cfg.cs] <= 2'b11;
            #200ps;
            vif.dev_rwds[cfg.cs] <= 2'b00;
            #200ps;
        end
    endtask

    function bit [31:0] byte_addr(bit [31:0] addr, bit second);
        return (addr * (cfg.dq_w / 4) + second * (cfg.dq_w / 8)) % cfg.mem_bytes;
    endfunction

    function bit [31:0] next_addr(bit [31:0] addr, bit linear);
        bit [31:0] mask = wrap_bytes_of(cr0[1:0], cfg.dq_w) / (cfg.dq_w / 4) - 1;
        return linear ? addr + 1 : (addr & ~mask) | ((addr + 1) & mask);
    endfunction

    // Access without the bus
    function bit [7:0] peek(bit [31:0] addr);
        return mem.exists(addr) ? mem[addr] : default_byte(cfg.cs, addr);
    endfunction

endclass
