typedef enum bit [1:0] {
    AXI_FIXED = 2'b00,
    AXI_INCR  = 2'b01,
    AXI_WRAP  = 2'b10
} axi_burst_e;

typedef enum bit [1:0] {
    RESP_OKAY   = 2'b00,
    RESP_EXOKAY = 2'b01,
    RESP_SLVERR = 2'b10,
    RESP_DECERR = 2'b11
} axi_resp_e;

typedef enum { CH_AW, CH_W, CH_B, CH_AR, CH_R } axi_channel_e;

typedef enum { STRB_FULL, STRB_RANDOM, STRB_NONE } axi_strb_e;

// Address of one beat of a burst. Only the first beat can be unaligned.
function automatic bit [31:0] axi_beat_addr(bit [31:0] addr, bit [7:0] len, bit [2:0] size,
                                            bit [1:0] burst, int beat);
    bit [31:0] bytes = (len + 32'd1) << size;
    bit [31:0] next  = ((addr >> size) << size) + (beat << size);
    if (beat == 0 || burst == AXI_FIXED)
        return addr;
    if (burst == AXI_WRAP)
        return (addr & ~(bytes - 1)) | (next & (bytes - 1));
    return next;
endfunction

// Byte lanes that belong to a beat on a bus of bus_bytes bytes.
function automatic bit [7:0] axi_lanes(bit [31:0] beat_addr, bit [2:0] size, int bus_bytes);
    int first = beat_addr % bus_bytes;
    int last  = ((beat_addr >> size) << size) % bus_bytes + (1 << size) - 1;
    axi_lanes = '0;
    for (int i = first; i <= last; i++)
        axi_lanes[i] = 1'b1;
endfunction
