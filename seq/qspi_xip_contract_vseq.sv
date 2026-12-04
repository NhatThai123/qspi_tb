`ifndef QSPI_XIP_CONTRACT_VSEQ_SV
`define QSPI_XIP_CONTRACT_VSEQ_SV

class qspi_xip_contract_vseq extends qspi_xip_base_vseq;
  `uvm_object_utils(qspi_xip_contract_vseq)

  // +QSPI_XIP_CLK_DIV=n (0..7): chay lai cac case o clk_div khac (mac dinh 1). Dung de khoanh vung bug phu thuoc clk_div.
  int unsigned xip_clk_div = 1;

  function new(string name = "qspi_xip_contract_vseq");
    super.new(name);
  endfunction

  // Normalize CLI / manifest tokens into canonical XIP_TC_001..XIP_TC_036 IDs
  static function string canonical_xip_case(string raw_case);
    string lc;
    lc = raw_case.tolower();
    if (lc == "smoke" || lc == "1" || lc == "001" || lc == "tc001" || lc == "tc_001" ||
        lc == "xip_001" || lc == "xip_tc_001" || lc == "xip_sanity_single_read")
      return "XIP_TC_001";
    if (lc == "2"  || lc == "002" || lc == "tc002" || lc == "tc_002" || lc == "xip_002" || lc == "xip_tc_002" || lc == "xip_enable_matrix")
      return "XIP_TC_002";
    if (lc == "3"  || lc == "003" || lc == "tc003" || lc == "tc_003" || lc == "xip_003" || lc == "xip_tc_003" || lc == "xip_quad_en_inactive")
      return "XIP_TC_003";
    if (lc == "4"  || lc == "004" || lc == "tc004" || lc == "tc_004" || lc == "xip_004" || lc == "xip_tc_004" || lc == "xip_quad_en_active")
      return "XIP_TC_004";
    if (lc == "5"  || lc == "005" || lc == "tc005" || lc == "tc_005" || lc == "xip_005" || lc == "xip_tc_005" || lc == "xip_disable_mid_transaction")
      return "XIP_TC_005";
    if (lc == "6"  || lc == "006" || lc == "tc006" || lc == "tc_006" || lc == "xip_006" || lc == "xip_tc_006" || lc == "xip_axi_arready_wait")
      return "XIP_TC_006";
    if (lc == "7"  || lc == "007" || lc == "tc007" || lc == "tc_007" || lc == "xip_007" || lc == "xip_tc_007" || lc == "xip_axi_arready_pulse")
      return "XIP_TC_007";
    if (lc == "8"  || lc == "008" || lc == "tc008" || lc == "tc_008" || lc == "xip_008" || lc == "xip_tc_008" || lc == "xip_axi_rready_backpress_short")
      return "XIP_TC_008";
    if (lc == "9"  || lc == "009" || lc == "tc009" || lc == "tc_009" || lc == "xip_009" || lc == "xip_tc_009" || lc == "xip_axi_rready_backpress_long")
      return "XIP_TC_009";
    if (lc == "10" || lc == "010" || lc == "tc010" || lc == "tc_010" || lc == "xip_010" || lc == "xip_tc_010" || lc == "xip_axi_b2b_reads")
      return "XIP_TC_010";
    if (lc == "11" || lc == "011" || lc == "tc011" || lc == "tc_011" || lc == "xip_011" || lc == "xip_tc_011" || lc == "xip_axi_arprot_sweep")
      return "XIP_TC_011";
    if (lc == "12" || lc == "012" || lc == "tc012" || lc == "tc_012" || lc == "xip_012" || lc == "xip_tc_012" || lc == "xip_axi_unaligned_char")
      return "XIP_TC_012";
    if (lc == "13" || lc == "013" || lc == "tc013" || lc == "tc_013" || lc == "xip_013" || lc == "xip_tc_013" || lc == "xip_endianness_byte_order")
      return "XIP_TC_013";
    if (lc == "14" || lc == "014" || lc == "tc014" || lc == "tc_014" || lc == "xip_014" || lc == "xip_tc_014" || lc == "xip_addr_3byte_mode")
      return "XIP_TC_014";
    if (lc == "15" || lc == "015" || lc == "tc015" || lc == "tc_015" || lc == "xip_015" || lc == "xip_tc_015" || lc == "xip_addr_4byte_mode")
      return "XIP_TC_015";
    if (lc == "16" || lc == "016" || lc == "tc016" || lc == "tc_016" || lc == "xip_016" || lc == "xip_tc_016" || lc == "xip_addr_boundary_16mb")
      return "XIP_TC_016";
    if (lc == "17" || lc == "017" || lc == "tc017" || lc == "tc_017" || lc == "xip_017" || lc == "xip_tc_017" || lc == "xip_data_stress_patterns")
      return "XIP_TC_017";
    if (lc == "18" || lc == "018" || lc == "tc018" || lc == "tc_018" || lc == "xip_018" || lc == "xip_tc_018" || lc == "xip_cmd_lanes_1_2_4")
      return "XIP_TC_018";
    if (lc == "19" || lc == "019" || lc == "tc019" || lc == "tc_019" || lc == "xip_019" || lc == "xip_tc_019" || lc == "xip_addr_lanes_1_2_4")
      return "XIP_TC_019";
    if (lc == "20" || lc == "020" || lc == "tc020" || lc == "tc_020" || lc == "xip_020" || lc == "xip_tc_020" || lc == "xip_data_lanes_1_2_4")
      return "XIP_TC_020";
    if (lc == "21" || lc == "021" || lc == "tc021" || lc == "tc_021" || lc == "xip_021" || lc == "xip_tc_021" || lc == "xip_dummy_cycles_0_to_15")
      return "XIP_TC_021";
    if (lc == "22" || lc == "022" || lc == "tc022" || lc == "tc_022" || lc == "xip_022" || lc == "xip_tc_022" || lc == "xip_mode_bits_a5")
      return "XIP_TC_022";
    if (lc == "23" || lc == "023" || lc == "tc023" || lc == "tc_023" || lc == "xip_023" || lc == "xip_tc_023" || lc == "xip_clk_div_sweep")
      return "XIP_TC_023";
    if (lc == "24" || lc == "024" || lc == "tc024" || lc == "tc_024" || lc == "xip_024" || lc == "xip_tc_024" || lc == "xip_cpol_cpha_all_modes")
      return "XIP_TC_024";
    if (lc == "25" || lc == "025" || lc == "tc025" || lc == "tc_025" || lc == "xip_025" || lc == "xip_tc_025" || lc == "xip_profile_0b_fast_read")
      return "XIP_TC_025";
    if (lc == "26" || lc == "026" || lc == "tc026" || lc == "tc_026" || lc == "xip_026" || lc == "xip_tc_026" || lc == "xip_profile_3b_dual_out")
      return "XIP_TC_026";
    if (lc == "27" || lc == "027" || lc == "tc027" || lc == "tc_027" || lc == "xip_027" || lc == "xip_tc_027" || lc == "xip_profile_6b_quad_out")
      return "XIP_TC_027";
    if (lc == "28" || lc == "028" || lc == "tc028" || lc == "tc_028" || lc == "xip_028" || lc == "xip_tc_028" || lc == "xip_profile_eb_quad_io")
      return "XIP_TC_028";
    if (lc == "29" || lc == "029" || lc == "tc029" || lc == "tc_029" || lc == "xip_029" || lc == "xip_tc_029" || lc == "xip_cs_delay_sweep")
      return "XIP_TC_029";
    if (lc == "30" || lc == "030" || lc == "tc030" || lc == "tc_030" || lc == "xip_030" || lc == "xip_tc_030" || lc == "xip_isolation_irq")
      return "XIP_TC_030";
    if (lc == "31" || lc == "031" || lc == "tc031" || lc == "tc_031" || lc == "xip_031" || lc == "xip_tc_031" || lc == "xip_err_fifo_full")
      return "XIP_TC_031";
    if (lc == "32" || lc == "032" || lc == "tc032" || lc == "tc_032" || lc == "xip_032" || lc == "xip_tc_032" || lc == "xip_recovery_after_err")
      return "XIP_TC_032";
    if (lc == "33" || lc == "033" || lc == "tc033" || lc == "tc_033" || lc == "xip_033" || lc == "xip_tc_033" || lc == "xip_csr_concurrent_access")
      return "XIP_TC_033";
    if (lc == "34" || lc == "034" || lc == "tc034" || lc == "tc_034" || lc == "xip_034" || lc == "xip_tc_034" || lc == "xip_mixed_pio_dma_xip")
      return "XIP_TC_034";
    if (lc == "35" || lc == "035" || lc == "tc035" || lc == "tc_035" || lc == "xip_035" || lc == "xip_tc_035" || lc == "xip_async_reset_in_flight")
      return "XIP_TC_035";
    if (lc == "36" || lc == "036" || lc == "tc036" || lc == "tc_036" || lc == "xip_036" || lc == "xip_tc_036" || lc == "xip_random_stress_1000")
      return "XIP_TC_036";
    return raw_case;
  endfunction

  // Helper: fill RX FIFO with 4 words (16B) via a PIO read without draining READ_RX
  virtual task prefill_pio_rx_fifo(bit [31:0] flash_addr = 32'h0002_0000);
    logic [31:0] status_val, fifo_val;
    qspi_agent_pkg::qspi_cfg fcfg;
    qspi_cmd_intent intent;
    bit quiescent_ok;

    wait_xip_quiescent(quiescent_ok);
    if (!quiescent_ok) return;

    fcfg = p_sequencer.cfg.flash_cfg_h;
    fcfg.prepare_device_profile();
    fcfg.cmd_lanes       = 2'b00;
    fcfg.addr_lanes      = 2'b00;
    fcfg.data_lanes      = 2'b00;
    fcfg.addr_bytes      = 2'b01;
    fcfg.mode_en         = 1'b0;
    fcfg.dummy_cycles    = 4'd0;
    fcfg.extra_dummy     = 8'd0;
    fcfg.dir             = 1'b1;
    fcfg.cpol            = 1'b0;
    fcfg.cpha            = 1'b0;
    fcfg.payload_len     = 16;
    fcfg.cs_delay        = 2'd0;
    fcfg.response_source = qspi_cfg::OVERRIDE_BUFFER;
    fcfg.read_bytes.delete();
    intent = qspi_cmd_intent::type_id::create("xip_prefill_intent");
    intent.expect_error      = 1'b0;
    intent.required_err_bits = 3'b000;
    intent.any_err_bits      = 3'b000;
    intent.allow_no_serial   = 1'b0;

    for (int unsigned i = 0; i < 16; i++) begin
      byte unsigned b;
      b = 8'(8'hD0 + i);
      fcfg.read_bytes.push_back(b);
      preload_flash_byte(flash_addr + i, b);
      intent.flash_bytes.push_back(b);
    end

    write_csr(QSPI_REG_INT_STAT,  32'h0000_001F);
    write_csr(QSPI_REG_CS_CTRL,   32'h0000_0001);
    write_csr(QSPI_REG_CLK_DIV,   32'h0000_0001);
    write_csr(QSPI_REG_CMD_CFG,   32'h0000_2040); // 1-1-1, 3B addr, RX=1
    write_csr(QSPI_REG_CMD_OP,    32'h0000_0003);
    write_csr(QSPI_REG_CMD_ADDR,  flash_addr);
    write_csr(QSPI_REG_CMD_LEN,   32'd16);
    write_csr(QSPI_REG_CMD_DUMMY, 32'h0000_0000);
    write_csr(QSPI_REG_LUT_CTRL,  32'h0000_0000);
    write_csr(QSPI_REG_CTRL,      32'h0000_0001); // ENABLE=1, XIP_EN=0

    if (p_sequencer.cmd_intent_ap != null)
      p_sequencer.cmd_intent_ap.write(intent);
    write_csr(QSPI_REG_CTRL, 32'h0000_0101); // ENABLE=1, CMD_TRIGGER=1

    for (int unsigned poll = 0; poll < 2000; poll++) begin
      read_csr(QSPI_REG_STATUS, status_val);
      if (status_val[0] === 1'b0) break;
    end
    read_csr(QSPI_REG_FIFO_STAT, fifo_val);
    if (fifo_val[7:4] !== 4'd4 || fifo_val[9] !== 1'b1) begin
      seq_error_count++;
      `uvm_error("XIP_PREFILL_RX", $sformatf(
        "Expected full RX FIFO (RX_LEVEL=4, RX_FULL=1) after 16B PIO read, got FIFO_STAT=0x%08h", fifo_val))
    end
  endtask

  // ---------------------------------------------------------------------------
  // Domain 1: XIP_TC_002 .. XIP_TC_005
  // ---------------------------------------------------------------------------
  virtual task run_tc002_enable_matrix();
    axil_master_transaction rsp_tr;
    logic [31:0] rdata;
    bit [31:0] addr;
    bit [31:0] exp_word;
    bit [1:0] combos[3];
    addr     = 32'h0000_0100;
    exp_word = 32'h1122_3344;
    combos   = '{2'b00, 2'b01, 2'b10};

    clear_flash_memory();
    preload_flash_word_msb(addr, exp_word);

    foreach (combos[i]) begin
      bit en_ctrl, en_xip;
      en_ctrl = combos[i][0];
      en_xip  = combos[i][1];
      configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)),
                    .enable_ctrl(en_ctrl), .enable_xip(en_xip));
      issue_xip_read(.addr(addr), .rsp_tr(rsp_tr), .expect_ar_timeout(1'b1), .ar_timeout_cycles(32));
      if (p_sequencer.cfg.flash_vif.qspi_cs_n !== 1'b1) begin
        seq_error_count++;
        `uvm_error("XIP_TC002_CS", $sformatf("Expected qspi_cs_n=1 when {XIP_EN,ENABLE}=%02b", combos[i]))
      end
      read_csr(QSPI_REG_STATUS, rdata);
      if (rdata[1:0] !== 2'b00) begin
        seq_error_count++;
        `uvm_error("XIP_TC002_STAT", $sformatf("Expected idle STATUS when disabled, got 0x%08h", rdata))
      end
      request_reset();
    end

    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)),
                  .enable_ctrl(1'b1), .enable_xip(1'b1));
    issue_xip_read(.addr(addr), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(exp_word));
  endtask

  virtual task run_tc003_quad_inactive();
    axil_master_transaction rsp_tr;
    bit io32_violated;
    bit stop_chk;
    io32_violated = 1'b0;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_0100, 32'hA55A_1234);
    preload_flash_word_msb(32'h0000_0104, 32'h5AA5_4321);

    configure_xip(.cmd_lanes(2'b00), .addr_lanes(2'b00), .data_lanes(2'b10),
                  .addr_bytes_enc(2'b01), .dummy_cycles(4'd8), .read_opcode(8'h6B),
                  .clk_div(3'(xip_clk_div)), .quad_en(1'b0));
    stop_chk = 1'b0;
    fork
      begin
        while (!stop_chk) begin
          @(posedge p_sequencer.cfg.clk_vif.clk);
          if (p_sequencer.cfg.clk_vif.rst_n === 1'b1 &&
              p_sequencer.cfg.flash_vif.qspi_cs_n === 1'b0 &&
              ((p_sequencer.cfg.flash_vif.flash_drive_en[2] === 1'b0 &&
                p_sequencer.cfg.flash_vif.qspi_io2 !== 1'bz) ||
               (p_sequencer.cfg.flash_vif.flash_drive_en[3] === 1'b0 &&
                p_sequencer.cfg.flash_vif.qspi_io3 !== 1'bz)))
            io32_violated = 1'b1;
        end
      end
      begin
        issue_xip_read(.addr(32'h0000_0100), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                       .check_data(1'b1), .exp_data(32'hA55A_1234));
        configure_xip(.cmd_lanes(2'b00), .addr_lanes(2'b10), .data_lanes(2'b10),
                      .addr_bytes_enc(2'b01), .mode_en(1'b1), .dummy_cycles(4'd6),
                      .read_opcode(8'hEB), .mode_bits(8'h00), .clk_div(3'(xip_clk_div)), .quad_en(1'b0));
        issue_xip_read(.addr(32'h0000_0104), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                       .check_data(1'b1), .exp_data(32'h5AA5_4321));
        stop_chk = 1'b1;
      end
    join
    if (io32_violated) begin
      seq_error_count++;
      `uvm_error("XIP_TC003_IO32", "DUT actively drove qspi_io[3:2] while CTRL.QUAD_EN=0")
    end
  endtask

  virtual task run_tc004_quad_active();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_0200, 32'hDEAD_BEEF);
    preload_flash_word_msb(32'h0000_0204, 32'hCAFE_F00D);

    configure_xip(.cmd_lanes(2'b00), .addr_lanes(2'b00), .data_lanes(2'b10),
                  .addr_bytes_enc(2'b01), .dummy_cycles(4'd8), .read_opcode(8'h6B),
                  .clk_div(3'(xip_clk_div)), .quad_en(1'b1));
    issue_xip_read(.addr(32'h0000_0200), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hDEAD_BEEF));

    configure_xip(.cmd_lanes(2'b00), .addr_lanes(2'b10), .data_lanes(2'b10),
                  .addr_bytes_enc(2'b01), .mode_en(1'b1), .dummy_cycles(4'd6),
                  .read_opcode(8'hEB), .mode_bits(8'hA5), .clk_div(3'(xip_clk_div)), .quad_en(1'b1));
    issue_xip_read(.addr(32'h0000_0204), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hCAFE_F00D));
  endtask

  virtual task run_tc005_disable_mid_trans();
    axil_master_transaction rsp_tr;
    logic [31:0] rdata;
    bit q_ok;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_0300, 32'h1357_2468);
    preload_flash_word_msb(32'h0000_0304, 32'h2468_1357);

    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd3));
    fork
      issue_xip_read(.addr(32'h0000_0300), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(32'h1357_2468));
      begin
        wait (p_sequencer.cfg.axil_vif != null &&
              p_sequencer.cfg.axil_vif.arvalid === 1'b1 &&
              p_sequencer.cfg.axil_vif.arready === 1'b1);
        repeat (4) @(posedge p_sequencer.cfg.clk_vif.clk);
        write_csr(QSPI_REG_CTRL, 32'h0000_0001); // Drop XIP_EN while keeping ENABLE=1
      end
    join
    wait_xip_quiescent(q_ok);
    read_csr(QSPI_REG_STATUS, rdata);
    if (rdata[1:0] !== 2'b00 || p_sequencer.cfg.flash_vif.qspi_cs_n !== 1'b1) begin
      seq_error_count++;
      `uvm_error("XIP_TC005_QUIESCE", $sformatf("Expected idle & CS_n=1 after drain, STATUS=0x%08h", rdata))
    end
    // Confirm subsequent AR is blocked once XIP_EN=0
    issue_xip_read(.addr(32'h0000_0304), .rsp_tr(rsp_tr), .expect_ar_timeout(1'b1), .ar_timeout_cycles(32));
    request_reset();
  endtask

  // ---------------------------------------------------------------------------
  // Domain 2: XIP_TC_006 .. XIP_TC_012
  // ---------------------------------------------------------------------------
  virtual task run_tc006_arready_wait();
    axil_master_transaction rsp_qs[$], rsp_tr;
    logic [31:0] addrs[$], exp_w[$];
    clear_flash_memory();
    for (int unsigned i = 0; i < 4; i++) begin
      preload_flash_word_msb(32'h0000_0400 + 4*i, 32'hA000_0001 + i);
    end
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd2));
    issue_xip_read(.addr(32'h0000_0400), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hA000_0001), .pre_arvalid_delay(5));
    // Force ARVALID=1 before ARREADY=1 via back-to-back pipelined requests
    addrs.push_back(32'h0000_0404); exp_w.push_back(32'hA000_0002);
    addrs.push_back(32'h0000_0408); exp_w.push_back(32'hA000_0003);
    addrs.push_back(32'h0000_040C); exp_w.push_back(32'hA000_0004);
    issue_xip_burst_b2b(addrs, exp_w, rsp_qs, 1'b1);
  endtask

  virtual task run_tc007_arready_pulse();
    axil_master_transaction rsp_qs[$];
    logic [31:0] addrs[$], exp_w[$];
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd2));
    for (int unsigned i = 0; i < 3; i++) begin
      logic [31:0] a, w;
      a = 32'h0000_0500 + 4*i;
      w = 32'hBEEF_1000 + i;
      preload_flash_word_msb(a, w);
      addrs.push_back(a);
      exp_w.push_back(w);
    end
    issue_xip_burst_b2b(addrs, exp_w, rsp_qs, 1'b1);
  endtask

  virtual task run_tc008_rready_backpress_short();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    for (int unsigned d = 1; d <= 3; d++) begin
      logic [31:0] a, w;
      a = 32'h0000_0580 + 4*d;
      w = 32'h3322_1100 + d;
      preload_flash_word_msb(a, w);
      // rtl/xip.v:177-179 drops o_rvalid if RREADY=0 on RVALID; use PRE_ASSERT RREADY deassertion window.
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w),
                     .rready_delay(d), .rready_default_high(1'b1));
    end
  endtask

  virtual task run_tc009_rready_backpress_long();
    axil_master_transaction rsp_tr;
    int unsigned delays[3];
    delays = '{10, 25, 50};
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    foreach (delays[i]) begin
      logic [31:0] a, w;
      a = 32'h0000_05C0 + 4*i;
      w = 32'h7766_5544 + i;
      preload_flash_word_msb(a, w);
      // rtl/xip.v:177-179 drops o_rvalid if RREADY=0 on RVALID; keep RREADY high before RVALID asserts.
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w),
                     .rready_delay(delays[i]), .rready_default_high(1'b1));
    end
  endtask

  virtual task run_tc010_b2b_reads();
    axil_master_transaction rsp_qs[$];
    logic [31:0] addrs[$], exp_w[$];
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    for (int unsigned i = 0; i < 5; i++) begin
      logic [31:0] a, w;
      a = 32'h0000_0600 + 4*i;
      w = 32'h9000_0100 + (i * 32'h0101_0101);
      preload_flash_word_msb(a, w);
      addrs.push_back(a);
      exp_w.push_back(w);
    end
    issue_xip_burst_b2b(addrs, exp_w, rsp_qs, 1'b1);
  endtask

  // VPlan XIP_TC_011: quet NGAU NHIEN du 8 gia tri s_arprot[2:0]. Spec 3.3/5.7: arprot khong duoc dien giai
  // -> moi lan doc cung 1 dia chi phai tra OKAY va cung du lieu.
  virtual task run_tc011_arprot_sweep();
    axil_master_transaction rsp_tr;
    logic [2:0] order[$];
    logic [31:0] a = 32'h0000_0680;
    logic [31:0] w = 32'h4455_66AA;
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    preload_flash_word_msb(a, w);
    for (int p = 0; p < 8; p++) order.push_back(3'(p));
    order.shuffle();
    foreach (order[i]) begin
      `uvm_info("XIP_TC011", $sformatf("read #%0d arprot=3'b%03b", i, order[i]), UVM_MEDIUM)
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w), .prot(order[i]));
    end
  endtask

  virtual task run_tc012_unaligned_char();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_0700, 32'h4433_2211);
    preload_flash_word_msb(32'h0000_0704, 32'h8877_6655);
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    for (int off = 1; off <= 3; off++) begin
      issue_xip_read(.addr(32'h0000_0700 + off), .rsp_tr(rsp_tr),
                     .exp_resp(2'b00), .check_data(1'b0), .char_unaligned(1'b1));
      if (rsp_tr != null && rsp_tr.resp == 2'b00 && $isunknown(rsp_tr.data)) begin
        seq_error_count++;
        `uvm_error("XIP_TC012_XZ", $sformatf("Unaligned read offset=%0d returned X/Z RDATA", off))
      end
    end
  endtask

  // ---------------------------------------------------------------------------
  // Domain 3: XIP_TC_013 .. XIP_TC_017
  // ---------------------------------------------------------------------------
  // VPlan XIP_TC_013: Flash B0=0x12,B1=0x34,B2=0x56,B3=0x78 tai dia chi A; doc 32-bit qua AXI.
  // Mong doi (VPlan): Little-Endian -> s_rdata = 32'h7856_3412. Fail neu ra 32'h1234_5678 (Big-Endian shift).
  // Case nay luon bat xip_rdata_le=1 de scoreboard cung dung oracle LE.
  virtual task run_tc013_endianness();
    axil_master_transaction rsp_tr;
    bit [31:0] a;
    p_sequencer.cfg.xip_rdata_le = 1'b1;
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    a = 32'h0000_0800;
    preload_flash_byte(a + 0, 8'h12);
    preload_flash_byte(a + 1, 8'h34);
    preload_flash_byte(a + 2, 8'h56);
    preload_flash_byte(a + 3, 8'h78);
    issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'h7856_3412));
    // Mau bat doi xung thu 2 de loai tru truong hop trung hop ngau nhien
    a = 32'h0000_0810;
    preload_flash_byte(a + 0, 8'h9A);
    preload_flash_byte(a + 1, 8'hBC);
    preload_flash_byte(a + 2, 8'hDE);
    preload_flash_byte(a + 3, 8'hF0);
    issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hF0DE_BC9A));
  endtask

  // VPlan XIP_TC_014: ADDR_BYTES=2'b01 (3-byte), doc dia chi ngau nhien 0x000000..0xFFFFFF
  // (gom 2 bien 0x000000/0xFFFFFC). Xip_sb do 24 bit dia chi tren SPI va doi chieu du lieu.
  virtual task run_tc014_addr_3byte();
    axil_master_transaction rsp_tr;
    logic [31:0] a, w;
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    for (int i = 0; i < 16; i++) begin
      case (i)
        0:       a = 32'h0000_0000;
        1:       a = 32'h00FF_FFFC;
        default: a = {8'h00, 22'($urandom_range(0, 22'h3FFFFF)), 2'b00};
      endcase
      w = $urandom();
      preload_flash_word_msb(a, w);
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  // VPlan XIP_TC_015: ADDR_BYTES=2'b10 (4-byte), doc vung cao 0x0100_0000..0x02FF_FFFF
  // (gom 2 bien 0x0100_0000/0x02FF_FFFC). Xip_sb do 32 bit dia chi tren SPI.
  virtual task run_tc015_addr_4byte();
    axil_master_transaction rsp_tr;
    logic [31:0] a, w;
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b10), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    for (int i = 0; i < 16; i++) begin
      case (i)
        0:       a = 32'h0100_0000;
        1:       a = 32'h02FF_FFFC;
        default: a = 32'h0100_0000 + (32'($urandom_range(0, 32'h01FF_FFFF >> 2)) << 2);
      endcase
      w = $urandom();
      preload_flash_word_msb(a, w);
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  virtual task run_tc016_addr_boundary_16mb();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_0000, 32'h1111_2222);
    preload_flash_word_msb(32'h00FF_FFFC, 32'hAAAA_5555);
    preload_flash_word_msb(32'h0100_0000, 32'hBBBB_6666);
    configure_xip(.addr_bytes_enc(2'b10), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    issue_xip_read(.addr(32'h00FF_FFFC), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hAAAA_5555));
    issue_xip_read(.addr(32'h0100_0000), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hBBBB_6666));
    issue_xip_read(.addr(32'h0000_0000), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'h1111_2222));
  endtask

  // VPlan XIP_TC_017: All 0s, All 1s, Walking 1s, Walking 0s (du 32 bit), 0x5555AAAA.
  virtual task run_tc017_data_patterns();
    axil_master_transaction rsp_tr;
    logic [31:0] pats[$];
    pats.push_back(32'h0000_0000);
    pats.push_back(32'hFFFF_FFFF);
    pats.push_back(32'h5555_AAAA);
    pats.push_back(32'hAAAA_5555);
    for (int b = 0; b < 32; b++) pats.push_back(32'h1 << b);     // walking 1s
    for (int b = 0; b < 32; b++) pats.push_back(~(32'h1 << b));  // walking 0s
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    foreach (pats[i]) begin
      logic [31:0] a;
      a = 32'h0000_1000 + (i * 4);
      preload_flash_word_msb(a, pats[i]);
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(pats[i]));
    end
  endtask

  // ---------------------------------------------------------------------------
  // Domain 4: XIP_TC_018 .. XIP_TC_024
  // ---------------------------------------------------------------------------
  virtual task run_tc018_cmd_lanes();
    axil_master_transaction rsp_tr;
    bit [1:0] lanes[3];
    lanes = '{2'b00, 2'b01, 2'b10};
    clear_flash_memory();
    foreach (lanes[i]) begin
      logic [31:0] a, w;
      a = 32'h0000_2000 + (i * 4);
      w = 32'hC1D0_0000 + i;
      preload_flash_word_msb(a, w);
      configure_xip(.cmd_lanes(lanes[i]), .addr_lanes(2'b00), .data_lanes(2'b00),
                    .addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)),
                    .quad_en(lanes[i] == 2'b10));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  virtual task run_tc019_addr_lanes();
    axil_master_transaction rsp_tr;
    bit [1:0] lanes[3];
    bit [1:0] widths[3];
    lanes  = '{2'b00, 2'b01, 2'b10};
    widths = '{2'b01, 2'b10, 2'b00}; // 3B, 4B, and 0B coverage
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_0000, 32'h0B00_FEED);
    foreach (widths[w_idx]) begin
      foreach (lanes[l_idx]) begin
        logic [31:0] a, w;
        a = (widths[w_idx] == 2'b00) ? 32'h0000_0000 :
            ((widths[w_idx] == 2'b10) ? (32'h0200_3000 + (l_idx * 4)) : (32'h0000_3000 + (l_idx * 4)));
        w = (widths[w_idx] == 2'b00) ? 32'h0B00_FEED : (32'hAD00_0000 | (w_idx << 8) | l_idx);
        if (widths[w_idx] != 2'b00)
          preload_flash_word_msb(a, w);
        configure_xip(.cmd_lanes(2'b00), .addr_lanes(lanes[l_idx]), .data_lanes(2'b00),
                      .addr_bytes_enc(widths[w_idx]), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)),
                      .quad_en(lanes[l_idx] == 2'b10));
        issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                       .check_data(1'b1), .exp_data(w));
      end
    end
  endtask

  virtual task run_tc020_data_lanes();
    axil_master_transaction rsp_tr;
    bit [1:0]  lanes[3];
    bit [7:0]  ops[3];
    bit [3:0]  dummies[3];
    lanes   = '{2'b00, 2'b01, 2'b10};
    ops     = '{8'h03, 8'h3B, 8'h6B};
    dummies = '{4'd0, 4'd8, 4'd8};
    clear_flash_memory();
    foreach (lanes[i]) begin
      logic [31:0] a, w;
      a = 32'h0000_4000 + (i * 4);
      w = 32'hDA7A_0000 + i;
      preload_flash_word_msb(a, w);
      configure_xip(.cmd_lanes(2'b00), .addr_lanes(2'b00), .data_lanes(lanes[i]),
                    .addr_bytes_enc(2'b01), .dummy_cycles(dummies[i]), .read_opcode(ops[i]),
                    .clk_div(3'(xip_clk_div)), .quad_en(lanes[i] == 2'b10));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  virtual task run_tc021_dummy_sweep();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    for (int unsigned d = 0; d < 16; d++) begin
      logic [31:0] a, w;
      a = 32'h0000_5000 + (d * 4);
      w = 32'hD000_0000 + d;
      preload_flash_word_msb(a, w);
      configure_xip(.addr_bytes_enc(2'b01), .dummy_cycles(4'(d)),
                    .read_opcode((d == 0) ? 8'h03 : 8'h0B), .clk_div(3'(xip_clk_div)));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  virtual task run_tc022_mode_bits();
    axil_master_transaction rsp_tr;
    bit [7:0] m_vals[3];
    m_vals = '{8'hA5, 8'h00, 8'hFF};
    clear_flash_memory();
    foreach (m_vals[i]) begin
      logic [31:0] a, w;
      a = 32'h0000_6000 + (i * 4);
      w = 32'h60DE_0000 | m_vals[i];
      preload_flash_word_msb(a, w);
      configure_xip(.cmd_lanes(2'b00), .addr_lanes(2'b10), .data_lanes(2'b10),
                    .addr_bytes_enc(2'b01), .mode_en(1'b1), .dummy_cycles(4'd4),
                    .read_opcode(8'hEB), .mode_bits(m_vals[i]), .clk_div(3'(xip_clk_div)), .quad_en(1'b1));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  virtual task run_tc023_clk_div_sweep();
    axil_master_transaction rsp_tr;
    logic [31:0] fifo_val;
    bit q_ok;
    clear_flash_memory();
    for (int d = 0; d < 8; d++) begin
      logic [31:0] a, w;
      a = 32'h0000_7000 + (d * 4);
      w = 32'hC1C0_0000 + d;
      preload_flash_word_msb(a, w);
      configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(d)));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
      wait_xip_quiescent(q_ok);
      read_csr(QSPI_REG_FIFO_STAT, fifo_val);
      if (fifo_val[7:4] !== 4'h0) begin
        seq_error_count++;
        `uvm_error("XIP_TC023_FIFO_LEAK", $sformatf(
          "CLK_DIV=%0d left non-zero RX_LEVEL=%0d in FIFO_STAT=0x%08h",
          d, fifo_val[7:4], fifo_val))
      end
    end
  endtask

  virtual task run_tc024_spi_modes();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    for (int m = 0; m < 4; m++) begin
      logic [31:0] a, w;
      a = 32'h0000_8000 + (m * 4);
      w = 32'h5110_0000 + m;
      preload_flash_word_msb(a, w);
      configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd2),
                    .cpol(m[1]), .cpha(m[0]));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
    end
  endtask

  // ---------------------------------------------------------------------------
  // Domain 5: XIP_TC_025 .. XIP_TC_029
  // ---------------------------------------------------------------------------
  virtual task run_profile_case(
    bit [1:0] addr_l, bit [1:0] data_l, bit mode_en, bit [3:0] dummy,
    bit [7:0] op, bit [7:0] mbits, bit quad_en, bit [31:0] addr, bit [31:0] word
  );
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    preload_flash_word_msb(addr, word);
    configure_xip(.cmd_lanes(2'b00), .addr_lanes(addr_l), .data_lanes(data_l),
                  .addr_bytes_enc(2'b01), .mode_en(mode_en), .dummy_cycles(dummy),
                  .read_opcode(op), .mode_bits(mbits), .clk_div(3'(xip_clk_div)), .quad_en(quad_en));
    issue_xip_read(.addr(addr), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(word));
  endtask

  virtual task run_tc029_cs_delay_sweep();
    axil_master_transaction rsp_tr;
    int unsigned cs_low_cycles[4];
    clear_flash_memory();
    for (int d = 0; d < 4; d++) begin
      logic [31:0] a, w;
      bit stop_meas;
      int unsigned low_cnt;
      a = 32'h0000_9000 + (d * 4);
      w = 32'hC5D0_0000 + d;
      preload_flash_word_msb(a, w);
      configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd3), .cs_delay(2'(d)));
      stop_meas = 1'b0;
      low_cnt   = 0;
      fork
        begin
          wait (p_sequencer.cfg.flash_vif.qspi_cs_n === 1'b0);
          while (p_sequencer.cfg.flash_vif.qspi_cs_n === 1'b0 && !stop_meas) begin
            @(posedge p_sequencer.cfg.clk_vif.clk);
            if (p_sequencer.cfg.flash_vif.qspi_cs_n === 1'b0) low_cnt++;
          end
        end
        begin
          issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                         .check_data(1'b1), .exp_data(w));
          stop_meas = 1'b1;
        end
      join
      cs_low_cycles[d] = low_cnt;
    end
    if (p_sequencer.cfg.flash_vif.qspi_cs_n !== 1'b1 ||
        cs_low_cycles[1] < cs_low_cycles[0] ||
        cs_low_cycles[2] < cs_low_cycles[1] ||
        cs_low_cycles[3] < cs_low_cycles[2] ||
        cs_low_cycles[3] <= cs_low_cycles[0]) begin
      seq_error_count++;
      `uvm_error("XIP_TC029_CS_DELAY", $sformatf(
        "CS_DELAY pin hold progression invalid: cycles=%p cs_n=%0b",
        cs_low_cycles, p_sequencer.cfg.flash_vif.qspi_cs_n))
    end
  endtask

  // ---------------------------------------------------------------------------
  // Domain 6: XIP_TC_030 .. XIP_TC_036
  // ---------------------------------------------------------------------------
  virtual task run_tc030_irq_isolation();
    axil_master_transaction rsp_tr;
    logic [31:0] rdata;
    clear_flash_memory();
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)), .int_en(5'h1F));
    for (int i = 0; i < 4; i++) begin
      logic [31:0] a, w;
      a = 32'h0000_A000 + (i * 4);
      w = 32'h1900_0000 + i;
      preload_flash_word_msb(a, w);
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w));
      read_csr(QSPI_REG_INT_STAT, rdata);
      if (rdata[2:0] !== 3'b000 || p_sequencer.cfg.clk_vif.irq !== 1'b0) begin
        seq_error_count++;
        `uvm_error("XIP_TC030_IRQ_LEAK", $sformatf(
          "XIP generated unexpected interrupt/IRQ: INT_STAT=0x%08h irq=%0b",
          rdata, p_sequencer.cfg.clk_vif.irq))
      end
    end
  endtask

  virtual task run_tc031_fifo_full_slverr();
    axil_master_transaction rsp_tr;
    logic [31:0] err_val, int_val;
    clear_flash_memory();
    prefill_pio_rx_fifo(32'h0002_0000);
    preload_flash_word_msb(32'h0002_0100, 32'h1122_3344);
    // Keep fifos intact: manually program XIP without reset, preserving prefilled RX FIFO
    write_csr(QSPI_REG_INT_STAT, 32'h0000_001F);
    p_sequencer.cfg.flash_cfg_h.prepare_device_profile();
    p_sequencer.cfg.flash_cfg_h.dir          = 1'b1;
    p_sequencer.cfg.flash_cfg_h.cmd_lanes    = 2'b00;
    p_sequencer.cfg.flash_cfg_h.addr_lanes   = 2'b00;
    p_sequencer.cfg.flash_cfg_h.data_lanes   = 2'b00;
    p_sequencer.cfg.flash_cfg_h.addr_bytes   = 2'b01;
    p_sequencer.cfg.flash_cfg_h.mode_en      = 1'b0;
    p_sequencer.cfg.flash_cfg_h.dummy_cycles = 4'd0;
    p_sequencer.cfg.flash_cfg_h.extra_dummy  = 8'd0;
    p_sequencer.cfg.flash_cfg_h.cpol         = 1'b0;
    p_sequencer.cfg.flash_cfg_h.cpha         = 1'b0;
    p_sequencer.cfg.flash_cfg_h.cs_delay     = 2'd0;
    p_sequencer.cfg.flash_cfg_h.payload_len  = 4;
    active_clk_div           = 3'd0;
    active_frame_sclk_edges  = 80;
    active_expect_err_budget = 1'b1;
    write_csr(QSPI_REG_CLK_DIV, 32'h0000_0000);
    write_csr(QSPI_REG_CS_CTRL, 32'h0000_0001);
    write_csr(QSPI_REG_XIP_CFG, 32'h0000_0040);
    write_csr(QSPI_REG_XIP_CMD, 32'h0000_0003);
    write_csr(QSPI_REG_CTRL,    32'h0000_0003);

    issue_xip_read(.addr(32'h0002_0100), .rsp_tr(rsp_tr), .exp_resp(2'b10));
    read_csr(QSPI_REG_ERR_STAT, err_val);
    read_csr(QSPI_REG_INT_STAT, int_val);
    if ((err_val[2:0] == 3'b000) || (int_val[2] !== 1'b1)) begin
      seq_error_count++;
      `uvm_error("XIP_TC031_ERR_STAT", $sformatf(
        "Expected ERR_STAT!=0 and INT_STAT.ERR=1 after FIFO full SLVERR, got ERR=0x%08h INT=0x%08h",
        err_val, int_val))
    end
    // Cleanly reset residual unpopped PIO prefill FIFO state before check_phase
    request_reset();
  endtask

  virtual task run_tc032_recovery_after_err();
    axil_master_transaction rsp_tr;
    logic [31:0] rdata;
    run_tc031_fifo_full_slverr();
    read_csr(QSPI_REG_STATUS, rdata);
    if (rdata[1:0] !== 2'b00) begin
      seq_error_count++;
      `uvm_error("XIP_TC032_RST_STAT", $sformatf("Expected idle STATUS=0 after reset, got 0x%08h", rdata))
    end
    clear_flash_memory();
    preload_flash_word_msb(32'h0002_0200, 32'h600D_F00D);
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    issue_xip_read(.addr(32'h0002_0200), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'h600D_F00D));
  endtask

  virtual task run_tc033_concurrent_apb();
    axil_master_transaction rsp_tr;
    logic [31:0] id_val, stat_val, fifo_val, ie_val;
    bit q_ok;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_B000, 32'hC01C_A9B0);
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd5));
    if (p_sequencer.xip_sb != null)
      p_sequencer.xip_sb.set_tc033_mode(1'b1);

    fork
      issue_xip_read(.addr(32'h0000_B000), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(32'hC01C_A9B0));
      begin
        wait (p_sequencer.cfg.axil_vif != null &&
              p_sequencer.cfg.axil_vif.arvalid === 1'b1 &&
              p_sequencer.cfg.axil_vif.arready === 1'b1);
        repeat (20) @(posedge p_sequencer.cfg.clk_vif.clk);
        read_csr(QSPI_REG_ID,        id_val);
        read_csr(QSPI_REG_STATUS,    stat_val);
        read_csr(QSPI_REG_FIFO_STAT, fifo_val);
        write_csr(QSPI_REG_INT_EN,   32'h0000_001F);
        read_csr(QSPI_REG_INT_EN,    ie_val);
        write_csr(QSPI_REG_INT_EN,   32'h0000_0000);
        if (id_val !== 32'h0A10_0102 || ie_val[4:0] !== 5'h1F) begin
          seq_error_count++;
          `uvm_error("XIP_TC033_APB_VAL", $sformatf("Concurrent APB readback bad ID=0x%08h IE=0x%08h", id_val, ie_val))
        end
      end
    join
    wait_xip_quiescent(q_ok);
    // Keep require_tc033_concurrency enabled until check_phase validates overlap counters
  endtask

  virtual task run_tc034_mixed_modes();
    axil_master_transaction rsp_tr;
    qspi_pio_transfer_vseq pio_wr, pio_rd;
    qspi_dma_contract_vseq dma_seq;
    logic [31:0] fifo_val;
    bit q_ok;

    // 1. PIO Write + PIO Read (cleanly drained so RX_LEVEL == 0 before mode switch)
    clear_flash_memory();
    pio_wr = qspi_pio_transfer_vseq::type_id::create("tc034_pio_wr");
    pio_wr.cmd.read_direction = 1'b0;
    pio_wr.cmd.opcode         = 8'h02;
    pio_wr.cmd.addr_bytes     = 3;
    pio_wr.cmd.address        = 32'h0005_0000;
    pio_wr.cmd.length         = 4;
    pio_wr.cmd.clk_div        = 3'd1;
    pio_wr.cmd.tx_bytes       = '{8'h12, 8'h34, 8'h56, 8'h78};
    pio_wr.start(p_sequencer, this);

    pio_rd = qspi_pio_transfer_vseq::type_id::create("tc034_pio_rd");
    pio_rd.cmd.read_direction = 1'b1;
    pio_rd.cmd.opcode         = 8'h03;
    pio_rd.cmd.addr_bytes     = 3;
    pio_rd.cmd.address        = 32'h0005_0000;
    pio_rd.cmd.length         = 8;
    pio_rd.cmd.clk_div        = 3'd1;
    for (int unsigned i = 0; i < 8; i++) pio_rd.cmd.flash_bytes.push_back(8'(8'hA0 + i));
    pio_rd.start(p_sequencer, this);

    read_csr(QSPI_REG_FIFO_STAT, fifo_val);
    if (fifo_val[7:4] !== 4'h0) begin
      seq_error_count++;
      `uvm_error("XIP_TC034_CLEAN_DRAIN", $sformatf("Expected clean RX_LEVEL=0 after PIO drain, got 0x%08h", fifo_val))
    end

    // 2. XIP Read
    preload_flash_word_msb(32'h0005_0200, 32'hA1B2_C3D4);
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    issue_xip_read(.addr(32'h0005_0200), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'hA1B2_C3D4));
    wait_xip_quiescent(q_ok);
    write_csr(QSPI_REG_CTRL, 32'h0000_0001); // Disable XIP before DMA

    // 3. DMA TX + RX transfers
    if (p_sequencer.axi_drv != null) begin
      dma_seq = qspi_dma_contract_vseq::type_id::create("tc034_dma_seq");
      dma_seq.selection = "smoke";
      dma_seq.start(p_sequencer, this);
    end else begin
      seq_error_count++;
      `uvm_error("XIP_TC034_NO_DMA", "XIP_TC_034 requires enable_dma_agent=1 (axi_drv handle)")
    end

    // 4. Switch back to XIP Read
    preload_flash_word_msb(32'h0005_0204, 32'h5566_7788);
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    issue_xip_read(.addr(32'h0005_0204), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'h5566_7788));
  endtask

  virtual task run_tc035_async_reset_in_flight();
    axil_master_transaction rsp_tr;
    clear_flash_memory();
    preload_flash_word_msb(32'h0000_C000, 32'hABAB_CDCD);
    preload_flash_word_msb(32'h0000_C004, 32'h1212_3434);
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'd4));

    fork
      issue_xip_read(.addr(32'h0000_C000), .rsp_tr(rsp_tr), .expect_reset_abort(1'b1));
      begin
        wait (p_sequencer.cfg.flash_vif.qspi_cs_n === 1'b0);
        repeat (10) @(posedge p_sequencer.cfg.flash_vif.qspi_sclk);
        request_reset();
      end
    join
    if (p_sequencer.cfg.flash_vif.qspi_cs_n !== 1'b1 ||
        p_sequencer.cfg.axil_vif.rvalid !== 1'b0) begin
      seq_error_count++;
      `uvm_error("XIP_TC035_RST_PINS", "Interfaces did not quiesce after async reset")
    end
    configure_xip(.addr_bytes_enc(2'b01), .read_opcode(8'h03), .clk_div(3'(xip_clk_div)));
    issue_xip_read(.addr(32'h0000_C004), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                   .check_data(1'b1), .exp_data(32'h1212_3434));
  endtask

  virtual task run_tc036_random_1000();
    axil_master_transaction rsp_tr;
    axil_master_transaction b2b_rsps[$];
    logic [31:0] addrs[$], exp_w[$];
    int unsigned tx_done;
    bit [1:0]  cmd_l, addr_l, data_l, addr_b, c_mode, cs_del;
    bit [2:0]  c_div;
    bit        m_en, r_high;
    bit [7:0]  r_op, m_bits;
    bit [3:0]  dum;
    bit        q_en;
    int unsigned r_del, ar_del;
    logic [31:0] rand_addr, rand_word;
    bit [1:0]  prof_cmd[6];
    bit [1:0]  prof_addr[6];
    bit [1:0]  prof_data[6];
    bit [7:0]  prof_op[6];
    bit [3:0]  prof_dum[6];
    bit        prof_men[6];
    bit        prof_qen[6];
    bit [3:0]  dum_buckets[9];
    bit [7:0]  mb_targets[4];
    bit [7:0]  op_targets[5];

    prof_cmd    = '{2'b00, 2'b00, 2'b00, 2'b00, 2'b00, 2'b10};
    prof_addr   = '{2'b00, 2'b00, 2'b01, 2'b00, 2'b10, 2'b10};
    prof_data   = '{2'b00, 2'b01, 2'b01, 2'b10, 2'b10, 2'b10};
    prof_op     = '{8'h03, 8'h3B, 8'hBB, 8'h6B, 8'hEB, 8'hEB};
    prof_dum    = '{4'd0,  4'd8,  4'd4,  4'd8,  4'd6,  4'd6};
    prof_men    = '{1'b0,  1'b0,  1'b1,  1'b0,  1'b1,  1'b1};
    prof_qen    = '{1'b0,  1'b0,  1'b0,  1'b1,  1'b1,  1'b1};
    dum_buckets = '{4'd0, 4'd1, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8, 4'd9, 4'd15};
    mb_targets  = '{8'h00, 8'hA5, 8'h5A, 8'hFF};
    op_targets  = '{8'h03, 8'h0B, 8'h3B, 8'h6B, 8'hEB};
    tx_done     = 0;
    clear_flash_memory();

    // 1A. Deterministic profile closure across all 6 canonical lane profiles x {3B, 4B}
    for (int unsigned p = 0; p < 6; p++) begin
      for (int unsigned ab = 0; ab < 2; ab++) begin
        logic [31:0] a, w;
        int unsigned idx;
        idx    = p * 2 + ab;
        addr_b = (ab == 0) ? 2'b01 : 2'b10;
        a      = (addr_b == 2'b10) ? (32'h0200_0000 + idx * 4) : (32'h0001_0000 + idx * 4);
        w      = 32'hA000_0000 + idx;
        preload_flash_word_msb(a, w);
        configure_xip(.cmd_lanes(prof_cmd[p]), .addr_lanes(prof_addr[p]), .data_lanes(prof_data[p]),
                      .addr_bytes_enc(addr_b), .mode_en(prof_men[p]), .dummy_cycles(prof_dum[p]),
                      .read_opcode(prof_op[p]), .mode_bits(mb_targets[idx % 4]), .clk_div(3'(xip_clk_div)),
                      .cpol(idx[1]), .cpha(idx[0]), .quad_en(prof_qen[p]), .cs_delay(2'(idx % 4)));
        // rtl/xip.v:177-179 drops o_rvalid on !RREADY; keep RREADY=1 prior to RVALID assertion.
        issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                       .check_data(1'b1), .exp_data(w), .prot(3'(idx % 8)),
                       .pre_arvalid_delay(idx % 3), .rready_delay(idx % 5),
                       .rready_default_high(1'b1));
        tx_done++;
      end
    end

    // 1B. Deterministic cross closure: 32 (spi_mode x clk_div), 18 (mode_en x dummy), 0B/0Bh/regions
    for (int unsigned i = 0; i < 32; i++) begin
      logic [31:0] a, w;
      c_mode = 2'(i / 8);
      c_div  = 3'(i % 8);
      m_en   = (i < 18) ? ((i >= 9) ? 1'b1 : 1'b0) : 1'(i % 2);
      dum    = dum_buckets[i % 9];
      // addr_b==2'b00 skips ADDR/MODE/DUMMY in RTL (qspi_controller.v:178-182); assign only when m_en==0 && dum==0.
      addr_b = (i == 0 || i == 18) ? 2'b00 : (((i % 2) == 0) ? 2'b01 : 2'b10);
      if (i == 0) begin
        cmd_l = 2'b01; addr_l = 2'b00; data_l = 2'b00; q_en = 1'b0; r_op = 8'h0B;
        a = 32'h0000_0000;
      end else if (i == 1) begin
        cmd_l = 2'b00; addr_l = 2'b00; data_l = 2'b00; q_en = 1'b0; r_op = 8'h03;
        a = 32'h0200_1004;
      end else if (i == 2) begin
        cmd_l = 2'b00; addr_l = 2'b00; data_l = 2'b00; q_en = 1'b0; r_op = op_targets[i % 5];
        addr_b = 2'b10; a = 32'h00FF_FFFC;
      end else if (i == 3) begin
        cmd_l = 2'b00; addr_l = 2'b00; data_l = 2'b00; q_en = 1'b0; r_op = op_targets[i % 5];
        addr_b = 2'b10; a = 32'h0100_0000;
      end else if (i == 4) begin
        cmd_l = 2'b00; addr_l = 2'b00; data_l = 2'b00; q_en = 1'b0; r_op = op_targets[i % 5];
        addr_b = 2'b10; a = 32'hFFFF_FFFC;
      end else begin
        cmd_l  = 2'b00;
        addr_l = (i % 3 == 0) ? 2'b01 : 2'b00;
        data_l = (i % 3 == 0) ? 2'b01 : 2'b00;
        q_en   = (i % 2 == 0);
        r_op   = op_targets[i % 5];
        a      = (addr_b == 2'b00) ? 32'h0000_0000 :
                 ((addr_b == 2'b10) ? (32'h0200_1000 + i * 4) : (32'h0002_0000 + i * 4));
      end
      w = 32'hF00D_0000 + i;
      preload_flash_word_msb(a, w);
      configure_xip(.cmd_lanes(cmd_l), .addr_lanes(addr_l), .data_lanes(data_l),
                    .addr_bytes_enc(addr_b), .mode_en(m_en), .dummy_cycles(dum),
                    .read_opcode(r_op), .mode_bits(mb_targets[i % 4]), .clk_div(c_div),
                    .cpol(c_mode[1]), .cpha(c_mode[0]), .quad_en(q_en), .cs_delay(2'(i % 4)));
      issue_xip_read(.addr(a), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                     .check_data(1'b1), .exp_data(w), .prot(3'(i % 8)),
                     .pre_arvalid_delay(i % 4), .rready_delay((i % 2) ? 5 : (i % 5)),
                     .rready_default_high(1'b1));
      tx_done++;
    end

    // 2. Constrained-random stress loop to reach 1000 transactions
    while (tx_done < 1000) begin
      if (((tx_done - 44) % 20) == 0) begin
        int unsigned prof_pick;
        prof_pick = $urandom_range(0, 5);
        addr_b    = $urandom_range(0, 1) ? 2'b01 : 2'b10;
        c_div     = ($urandom_range(0, 9) == 0) ? 3'($urandom_range(4, 7)) : 3'($urandom_range(0, 3));
        c_mode    = 2'($urandom_range(0, 3));
        cs_del    = 2'($urandom_range(0, 3));
        cmd_l     = prof_cmd[prof_pick];
        addr_l    = prof_addr[prof_pick];
        data_l    = prof_data[prof_pick];
        r_op      = prof_op[prof_pick];
        dum       = prof_dum[prof_pick];
        m_en      = prof_men[prof_pick];
        q_en      = prof_qen[prof_pick];
        m_bits    = 8'($urandom());
        configure_xip(.cmd_lanes(cmd_l), .addr_lanes(addr_l), .data_lanes(data_l),
                      .addr_bytes_enc(addr_b), .mode_en(m_en), .dummy_cycles(dum),
                      .read_opcode(r_op), .mode_bits(m_bits), .clk_div(c_div),
                      .cpol(c_mode[1]), .cpha(c_mode[0]), .quad_en(q_en), .cs_delay(cs_del));
      end

      // Occasional 3-deep B2B pipeline burst
      if ((1000 - tx_done) >= 3 && $urandom_range(0, 15) == 0) begin
        bit dup_addr;
        logic [31:0] eff_cand, eff_prev;
        addrs.delete();
        exp_w.delete();
        for (int k = 0; k < 3; k++) begin
          do begin
            rand_addr = ($urandom() & 32'h00FF_FFFC) | ((addr_b == 2'b10) ? 32'h0200_0000 : 32'h0);
            eff_cand  = (addr_b == 2'b01) ? {8'h00, rand_addr[23:0]} : rand_addr;
            dup_addr  = 1'b0;
            foreach (addrs[j]) begin
              eff_prev = (addr_b == 2'b01) ? {8'h00, addrs[j][23:0]} : addrs[j];
              if (eff_prev == eff_cand) dup_addr = 1'b1;
            end
          end while (dup_addr);
          rand_word = $urandom();
          preload_flash_word_msb(eff_cand, rand_word);
          addrs.push_back(rand_addr);
          exp_w.push_back(rand_word);
        end
        issue_xip_burst_b2b(addrs, exp_w, b2b_rsps, 1'b1);
        tx_done += 3;
      end else begin
        rand_addr = ($urandom() & 32'h00FF_FFFC) | ((addr_b == 2'b10) ? 32'h0200_0000 : 32'h0);
        rand_word = $urandom();
        preload_flash_word_msb((addr_b == 2'b01) ? {8'h00, rand_addr[23:0]} : rand_addr, rand_word);
        ar_del = $urandom_range(0, 4);
        r_del  = ($urandom_range(0, 4) == 0) ? $urandom_range(1, 8) : 0;
        r_high = 1'b1; // rtl/xip.v:177-179 drops o_rvalid on !RREADY (use PRE_ASSERT mode).
        issue_xip_read(.addr(rand_addr), .rsp_tr(rsp_tr), .exp_resp(2'b00),
                       .check_data(1'b1), .exp_data(rand_word),
                       .prot(3'($urandom_range(0, 7))),
                       .pre_arvalid_delay(ar_del), .rready_delay(r_del),
                       .rready_default_high(r_high));
        tx_done++;
      end
    end
    `uvm_info("XIP_TC036", $sformatf("Completed %0d constrained-random XIP stress reads (seq_errors=%0d)",
              tx_done, seq_error_count), UVM_LOW)
  endtask

  virtual task body();
    string cid;
    int unsigned pa_val;
    if ($value$plusargs("QSPI_XIP_CLK_DIV=%d", pa_val)) xip_clk_div = pa_val;
    if ($value$plusargs("QSPI_XIP_B2B_GAP=%d", pa_val)) b2b_gap = pa_val;
    cid = canonical_xip_case(xip_case);
    case (cid)
      "XIP_TC_001": run_xip_smoke();
      "XIP_TC_002": run_tc002_enable_matrix();
      "XIP_TC_003": run_tc003_quad_inactive();
      "XIP_TC_004": run_tc004_quad_active();
      "XIP_TC_005": run_tc005_disable_mid_trans();
      "XIP_TC_006": run_tc006_arready_wait();
      "XIP_TC_007": run_tc007_arready_pulse();
      "XIP_TC_008": run_tc008_rready_backpress_short();
      "XIP_TC_009": run_tc009_rready_backpress_long();
      "XIP_TC_010": run_tc010_b2b_reads();
      "XIP_TC_011": run_tc011_arprot_sweep();
      "XIP_TC_012": run_tc012_unaligned_char();
      "XIP_TC_013": run_tc013_endianness();
      "XIP_TC_014": run_tc014_addr_3byte();
      "XIP_TC_015": run_tc015_addr_4byte();
      "XIP_TC_016": run_tc016_addr_boundary_16mb();
      "XIP_TC_017": run_tc017_data_patterns();
      "XIP_TC_018": run_tc018_cmd_lanes();
      "XIP_TC_019": run_tc019_addr_lanes();
      "XIP_TC_020": run_tc020_data_lanes();
      "XIP_TC_021": run_tc021_dummy_sweep();
      "XIP_TC_022": run_tc022_mode_bits();
      "XIP_TC_023": run_tc023_clk_div_sweep();
      "XIP_TC_024": run_tc024_spi_modes();
      "XIP_TC_025": run_profile_case(2'b00, 2'b00, 1'b0, 4'd8, 8'h0B, 8'h00, 1'b0, 32'h0000_8100, 32'h0B0B_1234);
      "XIP_TC_026": run_profile_case(2'b00, 2'b01, 1'b0, 4'd8, 8'h3B, 8'h00, 1'b0, 32'h0000_8200, 32'h3B3B_5678);
      "XIP_TC_027": run_profile_case(2'b00, 2'b10, 1'b0, 4'd8, 8'h6B, 8'h00, 1'b1, 32'h0000_8300, 32'h6B6B_9ABC);
      "XIP_TC_028": run_profile_case(2'b10, 2'b10, 1'b1, 4'd6, 8'hEB, 8'hA5, 1'b1, 32'h0000_8400, 32'hEBEB_DEF0);
      "XIP_TC_029": run_tc029_cs_delay_sweep();
      "XIP_TC_030": run_tc030_irq_isolation();
      "XIP_TC_031": run_tc031_fifo_full_slverr();
      "XIP_TC_032": run_tc032_recovery_after_err();
      "XIP_TC_033": run_tc033_concurrent_apb();
      "XIP_TC_034": run_tc034_mixed_modes();
      "XIP_TC_035": run_tc035_async_reset_in_flight();
      "XIP_TC_036": run_tc036_random_1000();
      default: begin
        `uvm_fatal("XIP_CASE_UNKNOWN", $sformatf(
          "Unsupported +QSPI_XIP_CASE=%s (supported: smoke / XIP_TC_001..XIP_TC_036)", xip_case))
      end
    endcase
  endtask

endclass : qspi_xip_contract_vseq

`endif // QSPI_XIP_CONTRACT_VSEQ_SV
