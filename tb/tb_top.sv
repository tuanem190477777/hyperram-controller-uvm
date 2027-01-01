`timescale 1ns/1ps

// Parameters of the design, changed with +define+
`ifndef AXI_W
`define AXI_W 32
`endif
`ifndef DQ_W
`define DQ_W 8
`endif
`ifndef NUM_CS
`define NUM_CS 1
`endif

module tb_top;

    import uvm_pkg::*;
    import hr_env_pkg::*;
    import hr_test_pkg::*;

    localparam int MEM_BYTES = 32'h0200_0000;

    // 400 MHz, and an unrelated clock near 100 MHz
    logic clk_core = 1'b0;
    logic clk_apb  = 1'b0;
    always #1.25ns clk_core = ~clk_core;
    always #4.85ns clk_apb  = ~clk_apb;

    ctrl_if     ctrl (.clk_core(clk_core), .clk_apb(clk_apb));
    apb_if      apb  (.clk(clk_apb), .rst_n(ctrl.rst_n_apb));
    axi_if      axi  (.clk(clk_core), .rst_n(ctrl.rst_n_core));
    hyperbus_if hb   ();

    logic [`NUM_CS-1:0]   cs_n;
    logic [`DQ_W-1:0]     dq_o, dq_oe;
    logic [`DQ_W/8-1:0]   rwds_o, rwds_oe;
    logic [`AXI_W-1:0]    rdata;

    assign hb.cs_n        = {{(2 - `NUM_CS){1'b1}}, cs_n};
    assign hb.ctl_dq      = 16'(dq_o);
    assign hb.ctl_dq_oe   = 16'(dq_oe);
    assign hb.ctl_rwds    = 2'(rwds_o);
    assign hb.ctl_rwds_oe = 2'(rwds_oe);
    assign axi.rdata      = 64'(rdata);

    m_vlsit_hyperram_controller #(
        .PARA_AXI_DATA_W     (`AXI_W),
        .PARA_MEM_DQ_W       (`DQ_W),
        .PARA_MEM_SIZE_BYTES (MEM_BYTES),
        .PARA_NUM_CS         (`NUM_CS)
    ) dut (
        .i_clk_core        (clk_core),
        .i_clk_axi         (clk_core),
        .i_clk_apb         (clk_apb),
        .i_rst_n_core      (ctrl.rst_n_core),
        .i_rst_n_axi       (ctrl.rst_n_core),
        .i_rst_n_apb       (ctrl.rst_n_apb),
        .i_apb_psel        (apb.psel),
        .i_apb_penable     (apb.penable),
        .i_apb_pwrite      (apb.pwrite),
        .i_apb_paddr       (apb.paddr),
        .i_apb_pwdata      (apb.pwdata),
        .i_apb_pstrb       (apb.pstrb),
        .i_apb_pprot       (apb.pprot),
        .o_apb_pready      (apb.pready),
        .o_apb_prdata      (apb.prdata),
        .o_apb_pslverr     (apb.pslverr),
        .i_axi_awid        (axi.awid),
        .i_axi_awaddr      (axi.awaddr),
        .i_axi_awlen       (axi.awlen),
        .i_axi_awsize      (axi.awsize),
        .i_axi_awburst     (axi.awburst),
        .i_axi_awvalid     (axi.awvalid),
        .o_axi_awready     (axi.awready),
        .i_axi_wdata       (axi.wdata[`AXI_W-1:0]),
        .i_axi_wstrb       (axi.wstrb[`AXI_W/8-1:0]),
        .i_axi_wlast       (axi.wlast),
        .i_axi_wvalid      (axi.wvalid),
        .o_axi_wready      (axi.wready),
        .o_axi_bid         (axi.bid),
        .o_axi_bresp       (axi.bresp),
        .o_axi_bvalid      (axi.bvalid),
        .i_axi_bready      (axi.bready),
        .i_axi_arid        (axi.arid),
        .i_axi_araddr      (axi.araddr),
        .i_axi_arlen       (axi.arlen),
        .i_axi_arsize      (axi.arsize),
        .i_axi_arburst     (axi.arburst),
        .i_axi_arvalid     (axi.arvalid),
        .o_axi_arready     (axi.arready),
        .o_axi_rid         (axi.rid),
        .o_axi_rdata       (rdata),
        .o_axi_rresp       (axi.rresp),
        .o_axi_rlast       (axi.rlast),
        .o_axi_rvalid      (axi.rvalid),
        .i_axi_rready      (axi.rready),
        .i_mem_pwr_good    (ctrl.pwr_good),
        .o_rst_n_mem       (hb.rst_n),
        .o_hb_cs_n         (cs_n),
        .o_clk_hb          (hb.ck_pin),
        .o_clk_hb_n        (hb.ck_pin_n),
        .i_hb_dq           (hb.dq[`DQ_W-1:0]),
        .o_hb_dq           (dq_o),
        .o_hb_dq_oe        (dq_oe),
        .i_hb_rwds         (hb.rwds[`DQ_W/8-1:0]),
        .o_hb_rwds         (rwds_o),
        .o_hb_rwds_oe      (rwds_oe),
        .i_clk_cap         (hb.clk_cap),
        .o_hb_rwds_dly_sel (hb.tap),
        .o_int_hyperram    (ctrl.irq),
        .o_idle            (ctrl.idle),
        .i_scan_mode       (1'b0)
    );

    hr_sva u_sva (.ctrl(ctrl), .apb(apb), .axi(axi), .hb(hb));

    initial begin
        hr_env_cfg cfg;
        $timeformat(-9, 3, " ns", 12);
        cfg = new("cfg");
        cfg.axi_bytes = `AXI_W / 8;
        cfg.dq_w      = `DQ_W;
        cfg.num_cs    = `NUM_CS;
        cfg.mem_bytes = MEM_BYTES;
        uvm_config_db #(hr_env_cfg)::set(null, "*", "env_cfg", cfg);
        uvm_config_db #(virtual ctrl_if)::set(null, "*", "ctrl_vif", ctrl);
        uvm_config_db #(virtual hyperbus_if)::set(null, "*", "hb_vif", hb);
        uvm_config_db #(virtual apb_if)::set(null, "uvm_test_top.env.apb.*", "vif", apb);
        uvm_config_db #(virtual axi_if)::set(null, "uvm_test_top.env.axi.*", "vif", axi);
        uvm_config_db #(virtual hyperbus_if)::set(null, "uvm_test_top.env.hram.*", "vif", hb);
        run_test("hr_full_test");
    end

endmodule
