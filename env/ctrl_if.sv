`timescale 1ns/1ps

// Resets, power-good and the two status pins
interface ctrl_if (input logic clk_core, input logic clk_apb);

    logic rst_n_core = 1'b0;
    logic rst_n_apb  = 1'b0;
    logic pwr_good   = 1'b0;
    logic irq;
    logic idle;

endinterface
