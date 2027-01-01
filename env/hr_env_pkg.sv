`timescale 1ns/1ps

package hr_env_pkg;

    import uvm_pkg::*;
    import apb_pkg::*;
    import axi_pkg::*;
    import hyperram_pkg::*;
    import hr_ral_pkg::*;
    `include "uvm_macros.svh"

    `uvm_analysis_imp_decl(_apb)
    `uvm_analysis_imp_decl(_axi)
    `uvm_analysis_imp_decl(_hb)

    `include "hr_env_cfg.svh"
    `include "hr_scoreboard.svh"
    `include "hr_timing_checker.svh"
    `include "hr_coverage.svh"
    `include "hr_vsequencer.svh"
    `include "hr_env.svh"

endpackage
