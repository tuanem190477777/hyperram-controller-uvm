// Requests that the controller must refuse, with their counters and logs
class hr_error_vseq extends hr_base_vseq;

    `uvm_object_utils(hr_error_vseq)

    function new(string name = "hr_error_vseq");
        super.new(name);
    endfunction

    virtual task body();
        reset_all();
        p_sequencer.axi.set_fast();
        write_reg(regs.irq_en, '1);
        start_up();
        expect_events(1 << INIT_OK, "start");

        for (int dir = 0; dir < 2; dir++) begin
            refuse(make_item(dir, cfg.aperture(), 0, 2, AXI_INCR, STRB_FULL, 3), RESP_DECERR);
            refuse(make_item(dir, cfg.aperture(), 15, 2, AXI_INCR, STRB_FULL, 9), RESP_DECERR);
            refuse(make_item(dir, 32'hFFFF_FFFC, 0, 2, AXI_INCR, STRB_FULL, 15), RESP_DECERR);
            refuse(make_item(dir, 32'hFFFF_FF00, 7, 2, AXI_WRAP, STRB_FULL, 1), RESP_DECERR);
            refuse(make_item(dir, 32'h100, 3, 2, AXI_FIXED, STRB_FULL, 5), RESP_SLVERR);
            refuse(make_item(dir, cfg.aperture() - 4, 15, 2, AXI_FIXED, STRB_FULL, 6), RESP_SLVERR);
            refuse(make_item(dir, cfg.aperture(), 3, 2, AXI_FIXED, STRB_FULL, 7), RESP_DECERR);
        end

        // Mixed with good requests
        p_sequencer.axi.set_random();
        random_traffic(120, 40);
        wait_idle();
        check_log("mixed traffic");
        expect_events((1 << DECERR) | (1 << SLVERR), "mixed traffic");
        write_reg(regs.irq_en, '0);
        stop();
    endtask

    task refuse(axi_item item, axi_resp_e expected);
        int accesses = p_sequencer.log.size();
        run_item(item);
        expect_resp(item, expected);
        #200ns;
        if (p_sequencer.log.size() != accesses)
            `uvm_error("VSEQ", {"bus access for a refused request: ", item.convert2string()})
        check_log(item.convert2string());
        if (p_sequencer.ctrl.irq !== 1'b1)
            `uvm_error("VSEQ", "no interrupt for a refused request")
        expect_events(expected == RESP_DECERR ? 1 << DECERR : 1 << SLVERR, item.convert2string());
    endtask

    task check_log(string what);
        hr_scoreboard sb = p_sequencer.scoreboard;
        expect_reg(regs.err_cnt, {16'(sb.slverr_count), 16'(sb.decerr_count)}, '1, what);
        if (sb.err_resp[1] != 0) begin
            expect_reg(regs.err_ra, sb.err_addr[1], '1, what);
            expect_reg(regs.err_ri, {1'b1, 2'b00, sb.err_resp[1], sb.err_id[1]}, '1, what);
        end
        if (sb.err_resp[0] != 0) begin
            expect_reg(regs.err_wa, sb.err_addr[0], '1, what);
            expect_reg(regs.err_wi, {1'b1, 2'b00, sb.err_resp[0], sb.err_id[0]}, '1, what);
        end
    endtask

endclass
