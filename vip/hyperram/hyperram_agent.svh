// Monitor of the bus and one device model for each chip select
class hyperram_agent extends uvm_agent;

    `uvm_component_utils(hyperram_agent)

    hyperbus_monitor monitor;
    hyperram_device  device[];
    int              num_cs = 1;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        void'(uvm_config_db #(int)::get(this, "", "num_cs", num_cs));
        monitor = hyperbus_monitor::type_id::create("monitor", this);
        device  = new[num_cs];
        foreach (device[i])
            device[i] = hyperram_device::type_id::create($sformatf("device%0d", i), this);
    endfunction

endclass
