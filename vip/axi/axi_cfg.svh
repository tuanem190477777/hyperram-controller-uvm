// Behaviour of the manager. Tests can change it while it runs.
class axi_cfg extends uvm_object;

    `uvm_object_utils(axi_cfg)

    int unsigned bus_bytes       = 4;
    int unsigned max_outstanding = 6;    // for each direction, more than the design accepts
    int unsigned b_percent       = 100;  // chance of BREADY in a clock
    int unsigned r_percent       = 100;
    int unsigned w_percent       = 100;  // chance to send the next write beat
    bit          w_early         = 1'b0; // write data may go before its address

    function new(string name = "axi_cfg");
        super.new(name);
    endfunction

    function void set_fast();
        {b_percent, r_percent, w_percent} = {32'd100, 32'd100, 32'd100};
        max_outstanding = 6;
        w_early         = 1'b0;
    endfunction

    function void set_random();
        b_percent       = $urandom_range(100, 20);
        r_percent       = $urandom_range(100, 20);
        w_percent       = $urandom_range(100, 20);
        max_outstanding = $urandom_range(6, 1);
        w_early         = $urandom_range(1);
    endfunction

endclass
