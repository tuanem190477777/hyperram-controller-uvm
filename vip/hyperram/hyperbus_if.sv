`timescale 1ns/1ps

// HyperBus between the controller and up to two devices, with the board around it:
// shared DQ and RWDS wires, a pull-down on RWDS, the clock trace and the delay line
// that turns RWDS into the capture clock. An x8 bus uses the lower lanes.
interface hyperbus_if;

    // Controller side
    logic        rst_n;
    logic [1:0]  cs_n;
    logic        ck_pin;
    logic        ck_pin_n;
    logic [15:0] ctl_dq;
    logic [15:0] ctl_dq_oe;
    logic [1:0]  ctl_rwds;
    logic [1:0]  ctl_rwds_oe;
    logic [3:0]  tap;

    // Device side, one entry for each chip select
    logic [15:0] dev_dq      [2];
    logic        dev_dq_out  [2];      // data is ready
    logic        dev_dq_on   [2];      // cleared after CS# goes high
    wire         dev_dq_oe   [2];
    logic [1:0]  dev_rwds    [2];
    logic        dev_rwds_oe [2];

    // Board
    wire  [15:0] dq;
    tri0  [1:0]  rwds;
    logic        ck            = 1'b0;
    logic        clk_cap       = 1'b0;
    real         ck_delay_ns   = 0.0;  // needed when the controller does not centre CK

    initial begin
        for (int i = 0; i < 2; i++) begin
            dev_dq[i]      = '0;
            dev_dq_out[i]  = 1'b0;
            dev_dq_on[i]   = 1'b0;
            dev_rwds[i]    = '0;
            dev_rwds_oe[i] = 1'b0;
        end
    end

    for (genvar i = 0; i < 2; i++) begin : gen_oe
        assign dev_dq_oe[i] = dev_dq_out[i] & dev_dq_on[i];
    end
    for (genvar b = 0; b < 16; b++) begin : gen_dq
        assign dq[b] = ctl_dq_oe[b]  ? ctl_dq[b]    : 1'bz;
        assign dq[b] = dev_dq_oe[0]  ? dev_dq[0][b] : 1'bz;
        assign dq[b] = dev_dq_oe[1]  ? dev_dq[1][b] : 1'bz;
    end
    for (genvar b = 0; b < 2; b++) begin : gen_rwds
        assign rwds[b] = ctl_rwds_oe[b] ? ctl_rwds[b]    : 1'bz;
        assign rwds[b] = dev_rwds_oe[0] ? dev_rwds[0][b] : 1'bz;
        assign rwds[b] = dev_rwds_oe[1] ? dev_rwds[1][b] : 1'bz;
    end

    always @(ck_pin)
        ck <= #(ck_delay_ns) ck_pin;

    // About a quarter of a 200 MHz period, 50 ps for each tap
    always @(rwds[0])
        clk_cap <= #(1.0 + 0.05 * tap) rwds[0];

endinterface
