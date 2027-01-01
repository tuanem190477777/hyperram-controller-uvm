// One CS# low interval, or an edge of RESET#
class hyperbus_txn extends uvm_sequence_item;

    `uvm_object_utils(hyperbus_txn)

    hyperbus_kind_e kind;
    int             cs;
    logic [47:0]    ca;
    bit             read;
    bit             register;
    bit             linear;
    bit [31:0]      word_addr;     // address field of the command
    bit             twice;         // latency used twice
    int             latency;       // clocks, 0 for a register write
    int             units;         // data clocks that the controller asked for
    hyperbus_byte_t bytes[$];      // memory accesses, write data only for writes
    bit [15:0]      reg_data;      // register writes
    int             wrap_bytes;    // 0 for a linear burst
    int             clocks;        // rising edges of CK
    realtime        start_time;    // CS# low
    realtime        end_time;      // CS# high
    realtime        first_clock;
    realtime        ca1_end;       // falling edge of the second clock
    realtime        period_min;
    realtime        period_max;

    function new(string name = "hyperbus_txn");
        super.new(name);
    endfunction

    virtual function string convert2string();
        if (kind != HB_ACCESS)
            return kind.name();
        return $sformatf("CS%0d %s %s %s addr=%0h units=%0d latency=%0d", cs, read ? "RD" : "WR",
                         register ? "REG" : "MEM", linear ? "linear" : "wrapped",
                         word_addr, units, latency);
    endfunction

endclass
