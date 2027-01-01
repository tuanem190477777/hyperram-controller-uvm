`timescale 1ns/1ps

package hr_seq_pkg;

    import uvm_pkg::*;
    import apb_pkg::*;
    import axi_pkg::*;
    import hyperram_pkg::*;
    import hr_ral_pkg::*;
    import hr_env_pkg::*;
    `include "uvm_macros.svh"

    `include "hr_setup.svh"
    `include "hr_base_vseq.svh"
    `include "hr_reg_vseq.svh"
    `include "hr_init_vseq.svh"
    `include "hr_access_vseq.svh"
    `include "hr_error_vseq.svh"
    `include "hr_order_vseq.svh"
    `include "hr_cmd_vseq.svh"
    `include "hr_timeout_vseq.svh"
    `include "hr_reset_vseq.svh"
    `include "hr_random_vseq.svh"

endpackage
