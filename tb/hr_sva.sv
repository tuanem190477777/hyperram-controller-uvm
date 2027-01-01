`timescale 1ns/1ps

// Rules that can be checked on the pins alone
module hr_sva (ctrl_if ctrl, apb_if apb, axi_if axi, hyperbus_if hb);

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    wire clk   = ctrl.clk_core;
    wire rst_n = ctrl.rst_n_core;

    `define CHECK(NAME, PROP, TEXT) \
        NAME: assert property (@(posedge clk) disable iff (!rst_n) PROP) \
            else `uvm_error("SVA", {`"NAME: `", TEXT});

    // ------------------------------------------------------------------- AXI4

    wire [71:0] r = {axi.rdata, axi.rid, axi.rresp, axi.rlast};

    `CHECK(a_b_stable, (axi.bvalid && !axi.bready) |=> (axi.bvalid && $stable({axi.bid, axi.bresp})), "B changed before BREADY")
    `CHECK(a_r_stable, (axi.rvalid && !axi.rready) |=> (axi.rvalid && $stable(r)), "R changed before RREADY")
    `CHECK(a_axi_known, !$isunknown({axi.awready, axi.wready, axi.arready, axi.bvalid, axi.rvalid}), "unknown AXI control output")
    `CHECK(a_b_known, axi.bvalid |-> !$isunknown({axi.bid, axi.bresp}), "unknown B payload")
    `CHECK(a_r_known, axi.rvalid |-> !$isunknown({axi.rid, axi.rresp, axi.rlast}), "unknown R payload")
    `CHECK(a_ready_reset, (!hb.rst_n)[*20] |-> !(axi.awready || axi.arready), "AXI address ready while the device is in reset")

    // --------------------------------------------------------------- HyperBus

    `CHECK(a_one_cs, $countones(~hb.cs_n) <= 1, "two chip selects")
    `CHECK(a_hb_known, !$isunknown({hb.rst_n, hb.cs_n, hb.ck_pin, hb.ck_pin_n, hb.ctl_dq_oe, hb.ctl_rwds_oe}), "unknown HyperBus control output")
    // An access that is running may need one more clock period to end
    `CHECK(a_reset_start, (!hb.rst_n && ctrl.pwr_good) |-> !$fell(&hb.cs_n), "access starts while the device is in reset")
    `CHECK(a_reset_quiet, (!hb.rst_n)[*20] |-> (&hb.cs_n && !hb.ck_pin && hb.ctl_dq_oe == 0 && hb.ctl_rwds_oe == 0), "bus active while the device is in reset")
    `CHECK(a_ck_quiet, &hb.cs_n |-> !hb.ck_pin, "CK runs without a chip select")
    `CHECK(a_oe_quiet, &hb.cs_n |-> (hb.ctl_dq_oe == 0 && hb.ctl_rwds_oe == 0), "bus driven without a chip select")
    `CHECK(a_dq_fight, !((|hb.ctl_dq_oe) && (hb.dev_dq_oe[0] || hb.dev_dq_oe[1])), "controller and device drive DQ")
    `CHECK(a_rwds_fight, !((|hb.ctl_rwds_oe) && (hb.dev_rwds_oe[0] || hb.dev_rwds_oe[1])), "controller and device drive RWDS")

    // ----------------------------------------------------------------- Status

    `CHECK(a_idle, ctrl.idle |-> (&hb.cs_n && !axi.bvalid && !axi.rvalid), "idle while work is open")
    `CHECK(a_status_known, !$isunknown({ctrl.idle, ctrl.irq}), "unknown status output")

    `undef CHECK

    a_core_reset: assert property (@(posedge clk) !rst_n |-> (!hb.rst_n && &hb.cs_n && !hb.ck_pin && !ctrl.irq && !ctrl.idle &&
            !axi.awready && !axi.wready && !axi.arready && !axi.bvalid && !axi.rvalid))
        else `uvm_error("SVA", "a_core_reset: wrong outputs during the core reset")

    // ------------------------------------------------------------------- APB4

    a_apb_known: assert property (@(posedge apb.clk) disable iff (!apb.rst_n)
            !$isunknown(apb.pready) and ((apb.psel && apb.penable && apb.pready) |-> !$isunknown({apb.pslverr, apb.prdata})))
        else `uvm_error("SVA", "a_apb_known: unknown APB output")
    a_apb_end: assert property (@(posedge apb.clk) disable iff (!apb.rst_n)
            (apb.psel && apb.penable) |-> ##[0:200] (!apb.psel || apb.pready))
        else `uvm_error("SVA", "a_apb_end: no PREADY")

    // ------------------------------------------------- The rules were really tried

    c_b_wait:   cover property (@(posedge clk) disable iff (!rst_n) (axi.bvalid && !axi.bready)[*2]);
    c_r_wait:   cover property (@(posedge clk) disable iff (!rst_n) (axi.rvalid && !axi.rready)[*2]);
    c_turn:     cover property (@(posedge clk) disable iff (!rst_n) $fell(|hb.ctl_dq_oe) ##[1:80] $rose(hb.dev_dq_oe[0]));
    c_idle:     cover property (@(posedge clk) disable iff (!rst_n) $rose(ctrl.idle));

endmodule
