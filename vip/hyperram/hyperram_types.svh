typedef enum { HB_ACCESS, HB_RESET_LOW, HB_RESET_HIGH } hyperbus_kind_e;

typedef enum {
    DEV_OK,
    DEV_MUTE,       // no read strobe at all
    DEV_STOP,       // the read strobe stops after some data
    DEV_EXTRA       // extra strobe edges inside the read data
} device_fault_e;

typedef struct {
    bit [31:0] addr;
    bit [7:0]  data;
    bit        masked;
} hyperbus_byte_t;

localparam bit [31:0] ADDR_ID0  = 32'h000;
localparam bit [31:0] ADDR_ID1  = 32'h001;
localparam bit [31:0] ADDR_CR0  = 32'h800;
localparam bit [31:0] ADDR_CR1  = 32'h801;
localparam bit [15:0] CR0_RESET = 16'h8F2F;
localparam bit [15:0] CR1_RESET = 16'hFFC1;

// Clocks of the initial latency from CR0[7:4]; 0 for a reserved code
function automatic int latency_of(bit [15:0] cr0);
    case (cr0[7:4])
        4'hE:    return 3;
        4'hF:    return 4;
        4'h0:    return 5;
        4'h1:    return 6;
        4'h2:    return 7;
        4'h3:    return 8;
        default: return 0;
    endcase
endfunction

// Bytes of a wrapped group from CR0[1:0]
function automatic int wrap_bytes_of(bit [1:0] blen, int dq_w);
    int words[4] = '{64, 32, 8, 16};
    return words[blen] * 2 * (dq_w / 8);
endfunction

// Content of a byte that was never written
function automatic bit [7:0] default_byte(int cs, bit [31:0] addr);
    return addr[7:0] ^ addr[15:8] ^ addr[23:16] ^ (cs != 0 ? 8'hC3 : 8'h5A);
endfunction
