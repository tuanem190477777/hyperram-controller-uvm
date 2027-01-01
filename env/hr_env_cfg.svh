// Parameters of the elaborated design
class hr_env_cfg extends uvm_object;

    `uvm_object_utils(hr_env_cfg)

    int        axi_bytes     = 4;
    int        dq_w          = 8;
    int        num_cs        = 1;
    bit [31:0] mem_bytes     = 32'h0200_0000;  // one chip select
    int        page_bytes    = 1024;
    int        segment_bytes = 128;            // half of a data buffer
    realtime   core_period   = 2.5ns;

    function new(string name = "hr_env_cfg");
        super.new(name);
    endfunction

    // Bytes that move in one clock of the bus
    function int unit_bytes();
        return dq_w / 4;
    endfunction

    function bit [32:0] aperture();
        return num_cs * 33'(mem_bytes);
    endfunction

endclass
