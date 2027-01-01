// Values that software programs before it enables the controller
class hr_setup extends uvm_object;

    `uvm_object_utils(hr_setup)

    rand bit [7:0]  ck_div;
    rand bit        ck_diff, ck_phase;
    rand bit        wr_posted, merge_en, tmo_act;
    rand bit [1:0]  arb_mode;

    // One entry for each chip select
    rand bit [4:0]  init_lat[2];
    rand bit        fixed_lat[2], hybrid[2];
    rand bit [2:0]  drive[2], pasr[2];
    rand bit [1:0]  blen[2];
    rand bit [15:0] t_rp[2], t_rh[2], t_rph[2], t_vcs[2], t_csm[2], t_tmo[2];
    rand bit [7:0]  t_cshi[2], t_rwr[2], t_css[2], tap[2];

    constraint c_clock { ck_div dist {2 := 6, 4 := 2, 6 := 1, [8:16] :/ 1}; ck_div[0] == 0; }
    constraint c_ctrl  { arb_mode inside {[0:2]}; }
    constraint c_dev {
        foreach (init_lat[i]) {
            init_lat[i] inside {[3:8]};
            t_rp[i]   inside {[1:40]};
            t_rh[i]   inside {[1:40]};
            t_rph[i]  inside {[1:60]};
            t_vcs[i]  inside {[1:60]};
            t_cshi[i] inside {[1:8]};
            t_rwr[i]  inside {[0:14]};
            t_css[i]  inside {[0:3]};
            tap[i]    inside {[0:15]};
            t_csm[i]  >= 8 + t_css[i] + 2 * init_lat[i];
            t_csm[i]  dist {[20:40] :/ 2, [41:160] :/ 4, [161:799] :/ 2, 800 := 1};
            t_tmo[i]  dist {0 := 1, [16:600] :/ 3};
        }
    }
    constraint c_order { solve init_lat before t_csm; solve t_css before t_csm; }

    function new(string name = "hr_setup");
        super.new(name);
    endfunction

    // 200 MHz, short start-up
    function void set_fast();
        ck_div    = 2;
        ck_diff   = 0;
        ck_phase  = 0;
        wr_posted = 0;
        merge_en  = 0;
        tmo_act   = 0;
        arb_mode  = 0;
        foreach (init_lat[i]) begin
            init_lat[i]  = 7;
            fixed_lat[i] = 0;
            hybrid[i]    = 1;
            drive[i]     = 0;
            pasr[i]      = 0;
            blen[i]      = 3;
            t_rp[i]      = 10;
            t_rh[i]      = 10;
            t_rph[i]     = 20;
            t_vcs[i]     = 20;
            t_csm[i]     = 160;
            t_tmo[i]     = 200;
            t_cshi[i]    = 2;
            t_rwr[i]     = 7;
            t_css[i]     = 1;
            tap[i]       = 4;
        end
    endfunction

    function int min_csm(int cs);
        return (t_css[cs] == 0 ? 1 : t_css[cs]) + 5 + 2 * init_lat[cs];
    endfunction

endclass
