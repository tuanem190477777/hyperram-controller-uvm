// One AXI4 burst. The driver fills the response fields and then sets "finished".
class axi_item extends uvm_sequence_item;

    `uvm_object_utils(axi_item)

    rand bit         write;
    rand bit [3:0]   id;
    rand bit [31:0]  addr;
    rand bit [7:0]   len;
    rand bit [2:0]   size;
    rand axi_burst_e burst;
    rand axi_strb_e  strb_mode;
    rand bit [3:0]   delay;       // clocks before the address is sent
    int unsigned     bus_bytes = 4;

    bit [63:0]       data[];      // one entry for each beat
    bit [7:0]        strb[];
    axi_resp_e       resp[];      // R: one for each beat, B: one
    bit              finished;
    bit              aborted;     // lost in a reset
    realtime         start_time;
    realtime         end_time;

    constraint c_size   { (1 << size) <= bus_bytes; }
    constraint c_wrap   { burst == AXI_WRAP -> len inside {1, 3, 7, 15};
                          burst == AXI_WRAP -> (addr & ((32'd1 << size) - 1)) == 0; }
    constraint c_fixed  { burst == AXI_FIXED -> len <= 15; }
    constraint c_4k     { burst == AXI_INCR ->
                          ((addr & 32'hFFF) >> size) + len < (32'd4096 >> size); }
    constraint c_burst  { burst dist {AXI_INCR := 7, AXI_WRAP := 3}; }
    constraint c_len    { len dist {0 := 2, [1:15] :/ 6, [16:63] :/ 2, [64:255] :/ 1}; }
    constraint c_strb   { strb_mode dist {STRB_FULL := 6, STRB_RANDOM := 4, STRB_NONE := 1}; }
    constraint c_delay  { delay dist {0 := 6, [1:15] :/ 4}; }
    constraint c_order  { solve size before len; solve burst before len; solve len before addr; }

    function new(string name = "axi_item");
        super.new(name);
    endfunction

    function void post_randomize();
        fill();
    endfunction

    // Random data and strobes for the chosen address fields
    function void fill();
        bit [7:0] lanes;
        data = new[len + 1];
        strb = new[len + 1];
        foreach (data[i]) begin
            data[i] = {$urandom(), $urandom()};
            lanes   = axi_lanes(beat_addr(i), size, bus_bytes);
            case (strb_mode)
                STRB_FULL: strb[i] = lanes;
                STRB_NONE: strb[i] = '0;
                default:   strb[i] = lanes & $urandom();
            endcase
        end
    endfunction

    function bit [31:0] beat_addr(int beat);
        return axi_beat_addr(addr, len, size, burst, beat);
    endfunction

    function axi_resp_e worst_resp();
        worst_resp = RESP_OKAY;
        foreach (resp[i])
            if (resp[i] > worst_resp)
                worst_resp = resp[i];
    endfunction

    virtual function string convert2string();
        return $sformatf("%s id=%0d addr=%08h len=%0d size=%0d %s",
                         write ? "WR" : "RD", id, addr, len, size, burst.name());
    endfunction

endclass
