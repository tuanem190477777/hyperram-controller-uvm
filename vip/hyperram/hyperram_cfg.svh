// One HyperRAM device
class hyperram_cfg extends uvm_object;

    `uvm_object_utils(hyperram_cfg)

    int            cs              = 0;
    int            dq_w            = 8;
    bit [31:0]     mem_bytes       = 32'h0200_0000;
    bit [15:0]     id0             = 16'h0C81;
    bit [15:0]     id1             = 16'h0001;
    int unsigned   refresh_percent = 30;    // accesses that need twice the latency

    // Output delays in ps
    rand int unsigned t_dsv;    // CS# low to RWDS
    rand int unsigned t_ckd;    // CK edge to data
    rand int          t_skew;   // DQ against RWDS
    rand int unsigned t_dsz;    // CS# high to high impedance

    // Faults of the device, for read data
    device_fault_e fault       = DEV_OK;
    int unsigned   fault_count = 0;         // reads that get the fault
    int unsigned   fault_after = 4;         // data units before the fault
    bit            fault_reg   = 1'b0;      // also for register reads

    constraint c_time {
        t_dsv  inside {[1000:10000]};
        t_ckd  inside {[1000:5000]};
        t_skew inside {[-300:300]};
        t_dsz  inside {[1000:2000]};
    }

    function new(string name = "hyperram_cfg");
        super.new(name);
        {t_dsv, t_ckd, t_dsz} = {32'd4000, 32'd3000, 32'd1500};
    endfunction

endclass
