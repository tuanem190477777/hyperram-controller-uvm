// Every size, alignment, length and wrap, page and device borders, t_csm splits
class hr_access_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_access_vseq)

    function new(string name = "hr_access_vseq");
        super.new(name);
    endfunction

    virtual task body();
        int max_size = $clog2(cfg.axi_bytes);
        reset_all();
        p_sequencer.axi.set_fast();
        start_up();

        for (int size = 0; size <= max_size; size++)
            for (int offset = 0; offset < cfg.axi_bytes; offset++)
                for (int len = 0; len < 4; len++)
                    write_read(32'h2000 + 32 * $urandom_range(15) + offset, len, size, AXI_INCR,
                               axi_strb_e'($urandom_range(2)));
        wait_idle();

        borders(max_size);
        latencies();
        wraps(max_size);
        short_limit(max_size);
        stop();
    endtask

    // End of a page, end of a device, long bursts
    task borders(int max_size);
        bit [31:0] edge_addr[$] = '{32'h400, 32'h1000, cfg.mem_bytes, cfg.aperture()};
        foreach (edge_addr[i])
            for (int back = 1; back <= 4; back++) begin
                write_read(edge_addr[i] - back * cfg.axi_bytes, 0, max_size, AXI_INCR);
                write_read(edge_addr[i] - back * cfg.axi_bytes, back - 1, max_size, AXI_INCR);
                if (edge_addr[i] == 32'h400)
                    write_read(edge_addr[i] - back * cfg.axi_bytes, 7 + back, max_size, AXI_INCR);
            end
        write_read(32'h3000, 255, max_size, AXI_INCR);
        write_read(32'h3001, 255, 0, AXI_INCR);
        if (cfg.num_cs == 2)
            write_read(cfg.mem_bytes, 127, max_size, AXI_INCR);
        wait_idle();
    endtask

    task latencies();
        for (int lat = 3; lat <= 8; lat++)
            for (int fixed = 0; fixed < 2; fixed++) begin
                foreach (setup.init_lat[i]) begin
                    setup.init_lat[i]  = lat;
                    setup.fixed_lat[i] = fixed;
                    p_sequencer.dev_cfg[i].refresh_percent = 50;
                end
                restart();
                repeat (4)
                    write_read($urandom_range(cfg.num_cs - 1) * cfg.mem_bytes + $urandom_range(255), 3, 2, AXI_INCR);
                wait_idle();
            end
        setup.set_fast();
    endtask

    task wraps(int max_size);
        for (int blen = 0; blen < 4; blen++) begin
            foreach (setup.blen[i])
                setup.blen[i] = blen;
            setup.hybrid[0] = blen[0];
            restart();
            for (int size = 0; size <= max_size; size++)
                for (int k = 1; k <= 4; k++) begin
                    int len   = (1 << k) - 1;
                    int bytes = (len + 1) << size;
                    write_read(32'h4000 + bytes * $urandom_range(7), len, size, AXI_WRAP);
                    repeat (2)
                        write_read(32'h4000 + bytes * $urandom_range(7) + ($urandom_range(len) << size),
                                   len, size, AXI_WRAP, axi_strb_e'($urandom_range(1)));
                end
            wait_idle();
        end
    endtask

    // The smallest legal t_csm leaves room for one unit in the worst case
    task short_limit(int max_size);
        foreach (setup.t_csm[i])
            setup.t_csm[i] = setup.min_csm(i);
        for (int extra = 0; extra < 12; extra += 3) begin
            foreach (setup.t_csm[i])
                setup.t_csm[i] += extra;
            setup.merge_en = (extra == 6);
            restart();
            write_read(32'h5000 + extra, 7, max_size, AXI_INCR);
            write_read(32'h53F0, 15, max_size, AXI_INCR);
            for (int k = 1; k <= 4; k++)
                write_read(32'h6000 + (1 << max_size) * $urandom_range((1 << k) - 1), (1 << k) - 1, max_size, AXI_WRAP);
            wait_idle();
        end
        setup.set_fast();
        restart();
    endtask

endclass
