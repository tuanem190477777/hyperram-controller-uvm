// One handshake on one AXI channel, as seen by the monitor.
class axi_event extends uvm_sequence_item;

    `uvm_object_utils(axi_event)

    axi_channel_e channel;
    bit [3:0]     id;
    bit [31:0]    addr;
    bit [7:0]     len;
    bit [2:0]     size;
    bit [1:0]     burst;
    logic [63:0]  data;
    bit [7:0]     strb;
    bit           last;
    axi_resp_e    resp;
    longint       cycle;
    int unsigned  waits;    // clocks with VALID and without READY

    function new(string name = "axi_event");
        super.new(name);
    endfunction

    virtual function string convert2string();
        case (channel)
            CH_AW, CH_AR: return $sformatf("%s id=%0d addr=%08h len=%0d size=%0d burst=%0d",
                                           channel.name(), id, addr, len, size, burst);
            CH_W:         return $sformatf("CH_W data=%016h strb=%02h last=%0b", data, strb, last);
            CH_B:         return $sformatf("CH_B id=%0d resp=%s", id, resp.name());
            default:      return $sformatf("CH_R id=%0d data=%016h resp=%s last=%0b", id, data, resp.name(), last);
        endcase
    endfunction

endclass
