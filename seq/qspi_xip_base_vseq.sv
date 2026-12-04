`ifndef QSPI_XIP_BASE_VSEQ_SV
`define QSPI_XIP_BASE_VSEQ_SV

class qspi_xip_base_vseq extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(qspi_xip_base_vseq)
  `uvm_declare_p_sequencer(qspi_vsequencer)

  typedef apb_single_write_seq #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) apb_write_seq_t;
  typedef apb_single_read_seq  #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) apb_read_seq_t;

  string       xip_case = "smoke";
  int unsigned seq_error_count = 0;

  // Active XIP profile tracked for dynamic AXI4-Lite timeout budgeting
  bit [2:0]    active_clk_div            = 3'd1;
  int unsigned b2b_gap                   = 0;   // +QSPI_XIP_B2B_GAP=n : khoang nghi giua cac AR trong TC_010
  int unsigned active_frame_sclk_edges   = 75;
  bit          active_expect_err_budget  = 1'b0;

  function new(string name = "qspi_xip_base_vseq");
    super.new(name);
  endfunction

  virtual task pre_body();
    if (p_sequencer == null)
      `uvm_fatal("XIP_VSEQ_CFG", "p_sequencer is null")
    if (p_sequencer.cfg == null || p_sequencer.cfg.clk_vif == null)
      `uvm_fatal("XIP_VSEQ_CFG", "p_sequencer.cfg or clk_vif is null")
    if (p_sequencer.apb_seqr == null)
      `uvm_fatal("XIP_VSEQ_CFG", "p_sequencer.apb_seqr is null")
    if (p_sequencer.axil_seqr == null)
      `uvm_fatal("XIP_VSEQ_CFG", "p_sequencer.axil_seqr is null")
    if (p_sequencer.flash_slave == null)
      `uvm_fatal("XIP_VSEQ_CFG", "p_sequencer.flash_slave is null")
  endtask

  // ---------------------------------------------------------------------------
  // APB CSR Access Helpers (4-state & reset-abort aware)
  // ---------------------------------------------------------------------------
  virtual task write_csr_ext(
    input  bit [QSPI_APB_ADDR_WIDTH-1:0] addr,
    input  logic [31:0]                  wdata,
    input  logic [3:0]                   strb = 4'hF,
    input  logic [2:0]                   prot = 3'b000,
    output bit                           ok,
    output logic                         slverr
  );
    apb_write_seq_t seq;
    seq = apb_write_seq_t::type_id::create("xip_apb_wr");
    seq.addr = addr;
    seq.data = wdata;
    seq.strb = strb;
    seq.prot = prot;
    seq.start(p_sequencer.apb_seqr);
    if (seq.result != null && !seq.result.reset_abort && seq.result.setup_started) begin
      ok     = 1'b1;
      slverr = seq.result.slverr;
    end else begin
      ok     = 1'b0;
      slverr = 1'bx;
    end
  endtask

  virtual task write_csr(
    input bit [QSPI_APB_ADDR_WIDTH-1:0] addr,
    input logic [31:0]                  wdata,
    input logic [3:0]                   strb = 4'hF
  );
    bit   ok;
    logic slverr;
    write_csr_ext(addr, wdata, strb, 3'b000, ok, slverr);
    if (!ok || (slverr !== 1'b0)) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_APB_WR", $sformatf(
        "APB write failed at addr=0x%03h wdata=0x%08h strb=%04b (ok=%0b slverr=%0b)",
        addr, wdata, strb, ok, slverr))
    end
  endtask

  virtual task read_csr_ext(
    input  bit [QSPI_APB_ADDR_WIDTH-1:0] addr,
    output logic [31:0]                  rdata,
    output bit                           ok,
    output logic                         slverr,
    input  logic [2:0]                   prot = 3'b000
  );
    apb_read_seq_t seq;
    seq = apb_read_seq_t::type_id::create("xip_apb_rd");
    seq.addr = addr;
    seq.prot = prot;
    seq.start(p_sequencer.apb_seqr);
    if (seq.result != null && !seq.result.reset_abort && seq.result.setup_started) begin
      ok     = 1'b1;
      rdata  = seq.result.rdata;
      slverr = seq.result.slverr;
    end else begin
      ok     = 1'b0;
      rdata  = 'x;
      slverr = 1'bx;
    end
  endtask

  virtual task read_csr(
    input  bit [QSPI_APB_ADDR_WIDTH-1:0] addr,
    output logic [31:0]                  rdata
  );
    bit   ok;
    logic slverr;
    read_csr_ext(addr, rdata, ok, slverr, 3'b000);
    if (!ok || (slverr !== 1'b0) || $isunknown(rdata)) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_APB_RD", $sformatf(
        "APB read failed at addr=0x%03h (ok=%0b slverr=%0b rdata=0x%08h)",
        addr, ok, slverr, rdata))
    end
  endtask

  // ---------------------------------------------------------------------------
  // Coherent Flash BFM + Optional XIP Scoreboard Preload Helpers
  // ---------------------------------------------------------------------------
  virtual function void clear_flash_memory();
    if (p_sequencer.flash_slave == null)
      `uvm_fatal("XIP_VSEQ_MEM", "Cannot clear flash memory: flash_slave handle is null")
    p_sequencer.flash_slave.flash_mem.delete();
    if (p_sequencer.xip_sb != null)
      p_sequencer.xip_sb.clear_flash_ref();
  endfunction

  virtual function void preload_flash_byte(bit [31:0] flash_addr, byte unsigned val);
    if (p_sequencer.flash_slave == null)
      `uvm_fatal("XIP_VSEQ_MEM", "Cannot preload flash byte: flash_slave handle is null")
    p_sequencer.flash_slave.set_mem_byte(flash_addr, val);
    if (p_sequencer.xip_sb != null)
      p_sequencer.xip_sb.preload_byte(flash_addr, val);
  endfunction

  virtual function void preload_flash_word_msb(bit [31:0] flash_addr, bit [31:0] word_msb);
    if (p_sequencer.flash_slave == null)
      `uvm_fatal("XIP_VSEQ_MEM", "Cannot preload flash word: flash_slave handle is null")
    // Thu tu byte theo cfg.xip_rdata_le (xem qspi_env_cfg): word luon la gia tri mong doi tren s_rdata.
    for (int i = 0; i < 4; i++) begin
      p_sequencer.flash_slave.set_mem_byte(flash_addr + i,
        p_sequencer.cfg.xip_rdata_le ? word_msb[8*i +: 8] : word_msb[8*(3-i) +: 8]);
    end
    if (p_sequencer.xip_sb != null)
      p_sequencer.xip_sb.preload_word_msb(flash_addr, word_msb);
  endfunction

  // ---------------------------------------------------------------------------
  // Reset Service Helper (uses top reset controller, resets local budget track)
  // ---------------------------------------------------------------------------
  virtual task request_reset();
    p_sequencer.cfg.reset_request.trigger();
    wait (p_sequencer.cfg.clk_vif.rst_n === 1'b0);
    wait (p_sequencer.cfg.clk_vif.rst_n === 1'b1);
    repeat (4) @(posedge p_sequencer.cfg.clk_vif.clk);
    active_clk_div           = 3'd1;
    active_frame_sclk_edges  = 75;
    active_expect_err_budget = 1'b0;
  endtask

  // ---------------------------------------------------------------------------
  // Quiescence & Synchronization Helpers
  // ---------------------------------------------------------------------------
  virtual task wait_xip_quiescent(output bit quiescent_ok, input int unsigned max_polls = 2000);
    logic [31:0] status_val;
    int unsigned start_errs = seq_error_count;
    quiescent_ok = 1'b0;
    for (int unsigned poll = 0; poll < max_polls; poll++) begin
      read_csr(QSPI_REG_STATUS, status_val);
      if (seq_error_count != start_errs)
        return;
      if (status_val[0] === 1'b0 && status_val[1] === 1'b0) begin
        repeat (4) @(posedge p_sequencer.cfg.clk_vif.clk);
        quiescent_ok = 1'b1;
        return;
      end
    end
    seq_error_count++;
    `uvm_error("XIP_VSEQ_QUIESCENT_TIMEOUT", $sformatf(
      "Controller did not return to BUSY=0 & XIP_ACTIVE=0 within %0d polls (last STATUS=0x%08h)",
      max_polls, status_val))
  endtask

  // ---------------------------------------------------------------------------
  // Full XIP Configuration & Flash Profile Sync
  //   CSR layouts per VNCHIP Spec & rtl/csr.v:
  //     CTRL    (0x004): [4]=CPHA, [3]=CPOL, [2]=QUAD_EN, [1]=XIP_EN, [0]=ENABLE
  //     CLK_DIV (0x014): [2:0]=CLK_DIV
  //     CS_CTRL (0x018): [3:2]=CS_DELAY, [1]=CS_LEVEL, [0]=CS_AUTO
  //     XIP_CFG (0x01C): [12:9]=DUMMY, [8]=MODE_EN, [7:6]=ADDR_BYTES,
  //                      [5:4]=DATA_LANES, [3:2]=ADDR_LANES, [1:0]=CMD_LANES
  //     XIP_CMD (0x020): [23:16]=MODE_BITS, [7:0]=READ_OP
  // ---------------------------------------------------------------------------
  virtual task configure_xip(
    input bit [1:0]  cmd_lanes          = 2'b00,
    input bit [1:0]  addr_lanes         = 2'b00,
    input bit [1:0]  data_lanes         = 2'b00,
    input bit [1:0]  addr_bytes_enc     = 2'b01,
    input bit        mode_en            = 1'b0,
    input bit [3:0]  dummy_cycles       = 4'd0,
    input bit [7:0]  read_opcode        = 8'h03,
    input bit [7:0]  mode_bits          = 8'h00,
    input bit [2:0]  clk_div            = 3'd1,
    input bit        cpol               = 1'b0,
    input bit        cpha               = 1'b0,
    input bit        quad_en            = 1'b0,
    input bit [1:0]  cs_delay           = 2'd0,
    input bit        cs_auto            = 1'b1,
    input bit [4:0]  int_en             = 5'h00,
    input bit        enable_ctrl        = 1'b1,
    input bit        enable_xip         = 1'b1,
    input bit        expect_err_budget  = 1'b0
  );
    logic [31:0] xip_cfg_val, xip_cmd_val, cs_ctrl_val, ctrl_val, rdata;
    qspi_agent_pkg::qspi_cfg fcfg;
    bit [1:0] eff_cmd_lanes, eff_addr_lanes;
    int unsigned cmd_edges, addr_bits, addr_edges, mode_edges, data_edges;
    bit quiescent_ok;

    // 1. Wait for any in-flight activity to retire first, then disable CTRL
    wait_xip_quiescent(quiescent_ok);
    if (!quiescent_ok) return;
    write_csr(QSPI_REG_CTRL, 32'h0000_0000);
    wait_xip_quiescent(quiescent_ok);
    if (!quiescent_ok) return;

    // 2. Clear any residual interrupt flags (W1C)
    write_csr(QSPI_REG_INT_STAT, 32'h0000_001F);

    // 3. Synchronize Flash BFM/monitor configuration profile before enabling XIP.
    //    Call prepare_device_profile() FIRST so it does not overwrite mode_en,
    //    cs_delay, or payload_len.
    eff_cmd_lanes  = (cmd_lanes  == 2'b10 && !quad_en) ? 2'b00 : cmd_lanes;
    eff_addr_lanes = (addr_lanes == 2'b10 && !quad_en) ? 2'b00 : addr_lanes;

    fcfg = p_sequencer.cfg.flash_cfg_h;
    if (fcfg == null)
      `uvm_fatal("XIP_VSEQ_CFG", "p_sequencer.cfg.flash_cfg_h is null")
    fcfg.prepare_device_profile();
    fcfg.dir             = 1'b1; // XIP is read-only
    fcfg.cmd_lanes       = eff_cmd_lanes;
    fcfg.addr_lanes      = eff_addr_lanes;
    // RTL RX path (qspi_controller.v:650) uses raw i_data_lanes regardless of quad_en.
    fcfg.data_lanes      = data_lanes;
    fcfg.addr_bytes      = addr_bytes_enc;
    fcfg.mode_en         = mode_en;
    fcfg.dummy_cycles    = dummy_cycles;
    fcfg.extra_dummy     = 8'd0;
    fcfg.cpol            = cpol;
    fcfg.cpha            = cpha;
    fcfg.cs_delay        = cs_delay;
    fcfg.payload_len     = 4;

    // 4. Calculate frame SCLK edges from effective lane/address/mode/dummy/cs_delay profile
    cmd_edges  = 8 / ((eff_cmd_lanes  == 2'b10) ? 4 : ((eff_cmd_lanes  == 2'b01) ? 2 : 1));
    addr_bits  = (addr_bytes_enc == 2'b10) ? 32 : ((addr_bytes_enc == 2'b01) ? 24 : 0);
    addr_edges = addr_bits / ((eff_addr_lanes == 2'b10) ? 4 : ((eff_addr_lanes == 2'b01) ? 2 : 1));
    mode_edges = mode_en ? (8 / ((eff_addr_lanes == 2'b10) ? 4 : ((eff_addr_lanes == 2'b01) ? 2 : 1))) : 0;
    data_edges = 32 / ((data_lanes == 2'b10) ? 4 : ((data_lanes == 2'b01) ? 2 : 1));

    active_clk_div           = clk_div;
    active_frame_sclk_edges  = cmd_edges + addr_edges + mode_edges + int'(dummy_cycles) + data_edges + int'(cs_delay) + 8;
    active_expect_err_budget = expect_err_budget;

    // 5. Program CLK_DIV, CS_CTRL, XIP_CFG, XIP_CMD, INT_EN
    cs_ctrl_val = {28'h0, cs_delay, 1'b0, cs_auto};
    xip_cfg_val = {19'h0, dummy_cycles, mode_en, addr_bytes_enc, data_lanes, addr_lanes, cmd_lanes};
    xip_cmd_val = {8'h00, mode_bits, 8'h00, read_opcode};

    write_csr(QSPI_REG_CLK_DIV, {29'h0, clk_div});
    write_csr(QSPI_REG_CS_CTRL, cs_ctrl_val);
    write_csr(QSPI_REG_XIP_CFG, xip_cfg_val);
    write_csr(QSPI_REG_XIP_CMD, xip_cmd_val);
    write_csr(QSPI_REG_INT_EN,  {27'h0, int_en});

    // Verify all programmed configuration CSR readbacks
    read_csr(QSPI_REG_CLK_DIV, rdata);
    if (rdata !== {29'h0, clk_div}) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_CSR_RB", $sformatf("CLK_DIV readback mismatch: exp=0x%08h got=0x%08h", {29'h0, clk_div}, rdata))
    end
    read_csr(QSPI_REG_CS_CTRL, rdata);
    if (rdata !== cs_ctrl_val) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_CSR_RB", $sformatf("CS_CTRL readback mismatch: exp=0x%08h got=0x%08h", cs_ctrl_val, rdata))
    end
    read_csr(QSPI_REG_XIP_CFG, rdata);
    if (rdata !== xip_cfg_val) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_CSR_RB", $sformatf("XIP_CFG readback mismatch: exp=0x%08h got=0x%08h", xip_cfg_val, rdata))
    end
    read_csr(QSPI_REG_XIP_CMD, rdata);
    if (rdata !== xip_cmd_val) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_CSR_RB", $sformatf("XIP_CMD readback mismatch: exp=0x%08h got=0x%08h", xip_cmd_val, rdata))
    end
    read_csr(QSPI_REG_INT_EN, rdata);
    if (rdata !== {27'h0, int_en}) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_CSR_RB", $sformatf("INT_EN readback mismatch: exp=0x%08h got=0x%08h", {27'h0, int_en}, rdata))
    end

    // 6. Enable controller and XIP mode in CTRL ([4]=CPHA, [3]=CPOL, [2]=QUAD_EN, [1]=XIP_EN, [0]=ENABLE)
    ctrl_val = {27'h0, cpha, cpol, quad_en, enable_xip, enable_ctrl};
    write_csr(QSPI_REG_CTRL, ctrl_val);
    read_csr(QSPI_REG_CTRL, rdata);
    if (rdata !== ctrl_val) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_CSR_RB", $sformatf("CTRL readback mismatch: exp=0x%08h got=0x%08h", ctrl_val, rdata))
    end
  endtask

  // ---------------------------------------------------------------------------
  // Issue Single AXI4-Lite Read & Verify Response
  // ---------------------------------------------------------------------------
  virtual task issue_xip_read(
    input  logic [31:0]            addr,
    output axil_master_transaction rsp_tr,
    input  logic [1:0]             exp_resp             = 2'b00,
    input  bit                     check_data           = 1'b0,
    input  logic [31:0]            exp_data             = 32'h0,
    input  logic [2:0]             prot                 = 3'b000,
    input  int unsigned            pre_arvalid_delay    = 0,
    input  int unsigned            rready_delay         = 0,
    input  bit                     rready_default_high  = 1'b1,
    input  bit                     expect_ar_timeout    = 1'b0,
    input  int unsigned            ar_timeout_cycles    = 0,
    input  bit                     expect_reset_abort   = 1'b0,
    input  bit                     char_unaligned       = 1'b0
  );
    qspi_xip_read_seq rd_seq;
    if (p_sequencer.xip_sb != null && (exp_resp != 2'b00 || char_unaligned))
      p_sequencer.xip_sb.set_next_expected_resp(exp_resp, char_unaligned);

    rd_seq = qspi_xip_read_seq::type_id::create("rd_seq");
    rd_seq.addr                     = addr;
    rd_seq.prot                     = prot;
    rd_seq.pre_arvalid_delay_cycles = pre_arvalid_delay;
    rd_seq.rready_delay_cycles      = rready_delay;
    rd_seq.rready_default_high      = rready_default_high;
    rd_seq.expect_ar_timeout        = expect_ar_timeout;
    rd_seq.ar_timeout_override      = (ar_timeout_cycles > 0) ? ar_timeout_cycles : 64;
    rd_seq.use_dynamic_budget       = (p_sequencer.cfg.axil_cfg_h != null);
    rd_seq.axil_cfg_h               = p_sequencer.cfg.axil_cfg_h;
    rd_seq.dyn_clk_div              = int'(active_clk_div);
    rd_seq.dyn_frame_sclk_edges     = active_frame_sclk_edges;
    rd_seq.dyn_is_err_path          = (exp_resp != 2'b00) || active_expect_err_budget;
    rd_seq.start(p_sequencer.axil_seqr);
    rsp_tr = rd_seq.rsp_tr;

    if (rsp_tr == null) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_RD_NULL", $sformatf("Null AXI4-Lite response item for addr=0x%08h", addr))
      return;
    end
    if (expect_ar_timeout) begin
      if (rsp_tr.completion_status !== AXIL_STATUS_AR_TIMEOUT || rsp_tr.ar_accepted) begin
        seq_error_count++;
        `uvm_error("XIP_VSEQ_EXP_AR_TO", $sformatf(
          "Expected AR timeout at addr=0x%08h, got status=%s ar_accepted=%0b r_completed=%0b",
          addr, rsp_tr.completion_status.name(), rsp_tr.ar_accepted, rsp_tr.r_completed))
      end
      return;
    end
    if (expect_reset_abort) begin
      if (!rsp_tr.reset_abort) begin
        seq_error_count++;
        `uvm_error("XIP_VSEQ_EXP_RST_ABORT", $sformatf(
          "Expected reset_abort at addr=0x%08h, got status=%s ar_accepted=%0b r_completed=%0b",
          addr, rsp_tr.completion_status.name(), rsp_tr.ar_accepted, rsp_tr.r_completed))
      end
      return;
    end
    if (rsp_tr.timed_out || rsp_tr.reset_abort || !rsp_tr.ar_accepted || !rsp_tr.r_completed) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_RD_INCOMPLETE", $sformatf(
        "AXI4-Lite read addr=0x%08h incomplete: ar_accepted=%0b r_completed=%0b timed_out=%0b reset_abort=%0b",
        addr, rsp_tr.ar_accepted, rsp_tr.r_completed, rsp_tr.timed_out, rsp_tr.reset_abort))
      return;
    end
    if (char_unaligned) begin
      if (rsp_tr.resp !== 2'b00 && rsp_tr.resp !== 2'b10) begin
        seq_error_count++;
        `uvm_error("XIP_VSEQ_RRESP_MISMATCH", $sformatf(
          "AXI4-Lite unaligned read char addr=0x%08h illegal RRESP=%02b (expected OKAY or SLVERR, data=0x%08h)",
          addr, rsp_tr.resp, rsp_tr.data))
      end
    end else if (rsp_tr.resp !== exp_resp) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_RRESP_MISMATCH", $sformatf(
        "AXI4-Lite read addr=0x%08h RRESP mismatch: exp=%02b got=%02b (data=0x%08h)",
        addr, exp_resp, rsp_tr.resp, rsp_tr.data))
    end
    if (check_data && !char_unaligned && exp_resp == 2'b00 && rsp_tr.data !== exp_data) begin
      seq_error_count++;
      `uvm_error("XIP_VSEQ_RDATA_MISMATCH", $sformatf(
        "AXI4-Lite read addr=0x%08h RDATA mismatch: exp=0x%08h got=0x%08h",
        addr, exp_data, rsp_tr.data))
    end
  endtask

  // Issue N pipelined (back-to-back) AXI4-Lite reads using pipeline_ar=1
  virtual task issue_xip_burst_b2b(
    input  logic [31:0]            addrs[$],
    input  logic [31:0]            exp_words[$],
    output axil_master_transaction rsp_qs[$],
    input  bit                     check_data = 1'b1
  );
    qspi_xip_b2b_burst_seq b2b_seq;
    int unsigned           n_items;
    n_items = addrs.size();
    rsp_qs.delete();
    if (n_items == 0) return;

    b2b_seq = qspi_xip_b2b_burst_seq::type_id::create("b2b_seq");
    foreach (addrs[i]) b2b_seq.addrs.push_back(addrs[i]);
    b2b_seq.use_dynamic_budget   = (p_sequencer.cfg.axil_cfg_h != null);
    b2b_seq.axil_cfg_h           = p_sequencer.cfg.axil_cfg_h;
    b2b_seq.ar_gap               = b2b_gap;
    b2b_seq.dyn_clk_div          = int'(active_clk_div);
    b2b_seq.dyn_frame_sclk_edges = active_frame_sclk_edges;
    b2b_seq.dyn_is_err_path      = active_expect_err_budget;
    b2b_seq.start(p_sequencer.axil_seqr, this);
    rsp_qs = b2b_seq.rsp_qs;

    for (int unsigned k = 0; k < n_items; k++) begin
      axil_master_transaction rsp_item;
      rsp_item = (k < rsp_qs.size()) ? rsp_qs[k] : null;
      if (rsp_item == null || rsp_item.timed_out || rsp_item.reset_abort ||
          !rsp_item.ar_accepted || !rsp_item.r_completed || rsp_item.resp !== 2'b00) begin
        seq_error_count++;
        `uvm_error("XIP_VSEQ_B2B_ERR", $sformatf(
          "Pipelined B2B read[%0d] failed at addr=0x%08h", k, addrs[k]))
      end else if (check_data && k < exp_words.size() && rsp_item.data !== exp_words[k]) begin
        seq_error_count++;
        `uvm_error("XIP_VSEQ_B2B_DATA", $sformatf(
          "Pipelined B2B read[%0d] addr=0x%08h RDATA mismatch: exp=0x%08h got=0x%08h",
          k, addrs[k], exp_words[k], rsp_item.data))
      end
    end
  endtask

  // ---------------------------------------------------------------------------
  // XIP_TC_001 (CP3 Strict Smoke Test): xip_sanity_single_read
  //   Setup : 1-1-1, 3B addr (2'b01), 0 dummy, DIV=1, Mode 0, Opcode 03h
  //   Check : Read 1 word at 0x0000_0100 (preloaded 0xCAFE_BABE LE);
  //           verify RRESP=OKAY, RDATA matches Flash LE, STATUS.BUSY/XIP_ACTIVE
  //           return to 0, and INT_STAT=0.
  // ---------------------------------------------------------------------------
  virtual task run_xip_smoke();
    logic [31:0]            rdata;
    axil_master_transaction rsp_tr;
    bit [31:0]              test_addr = 32'h0000_0100;
    bit [31:0]              test_word = 32'hCAFE_BABE;
    longint unsigned        lat_cycles;

    `uvm_info("XIP_SMOKE", "=== Starting CP3 Smoke Test: XIP_TC_001 (xip_sanity_single_read) ===", UVM_LOW)

    // 1. Verify Controller ID and reset baseline
    read_csr(QSPI_REG_ID, rdata);
    if (rdata !== 32'h0A10_0102) begin
      seq_error_count++;
      `uvm_error("XIP_SMOKE_ID", $sformatf("QSPI_REG_ID mismatch: exp=0x0A100102 got=0x%08h", rdata))
    end

    // 2. Preload Flash BFM and XIP Scoreboard reference memory at 0x0000_0100
    clear_flash_memory();
    preload_flash_word_msb(test_addr, test_word);

    // 3. Configure XIP: 1-1-1, 3B address, 0 dummy, DIV=1, Mode 0, Opcode 03h
    configure_xip(
      .cmd_lanes      (2'b00),
      .addr_lanes     (2'b00),
      .data_lanes     (2'b00),
      .addr_bytes_enc (2'b01),
      .mode_en        (1'b0),
      .dummy_cycles   (4'd0),
      .read_opcode    (8'h03),
      .mode_bits      (8'h00),
      .clk_div        (3'd1),
      .cpol           (1'b0),
      .cpha           (1'b0),
      .quad_en        (1'b0),
      .cs_delay       (2'd0),
      .cs_auto        (1'b1),
      .int_en         (5'h1F),
      .enable_ctrl    (1'b1),
      .enable_xip     (1'b1)
    );

    // 4. Issue single 32-bit aligned AXI4-Lite read at 0x0000_0100
    if (seq_error_count > 0) begin
      `uvm_error("XIP_SMOKE_ABORT", $sformatf(
        "Aborting XIP_TC_001 before AR launch due to %0d setup/CSR errors", seq_error_count))
      return;
    end
    issue_xip_read(
      .addr       (test_addr),
      .rsp_tr     (rsp_tr),
      .exp_resp   (2'b00),
      .check_data (1'b1),
      .exp_data   (test_word)
    );

    // 5. Wait for controller quiescence and verify post-transfer CSR state
    begin
      bit quiescent_ok;
      wait_xip_quiescent(quiescent_ok);
    end

    read_csr(QSPI_REG_STATUS, rdata);
    if (rdata[1:0] !== 2'b00) begin
      seq_error_count++;
      `uvm_error("XIP_SMOKE_STATUS", $sformatf(
        "Expected STATUS.{XIP_ACTIVE,BUSY}=2'b00 after read completion, got STATUS=0x%08h", rdata))
    end

    read_csr(QSPI_REG_INT_STAT, rdata);
    if (rdata[2:0] !== 3'b000) begin
      seq_error_count++;
      `uvm_error("XIP_SMOKE_INT_STAT", $sformatf(
        "Expected INT_STAT[2:0] (ERR/DMA_DONE/CMD_DONE) = 0 after clean XIP read, got INT_STAT=0x%08h", rdata))
    end

    read_csr(QSPI_REG_ERR_STAT, rdata);
    if (rdata[2:0] !== 3'b000) begin
      seq_error_count++;
      `uvm_error("XIP_SMOKE_ERR_STAT", $sformatf(
        "Expected ERR_STAT=0 after clean XIP read, got ERR_STAT=0x%08h", rdata))
    end

    read_csr(QSPI_REG_FIFO_STAT, rdata);
    if (rdata[7:0] !== 8'h00) begin
      seq_error_count++;
      `uvm_error("XIP_SMOKE_FIFO_STAT", $sformatf(
        "Expected FIFO_STAT RX/TX levels = 0 after XIP read, got FIFO_STAT=0x%08h", rdata))
    end

    lat_cycles = (rsp_tr != null && rsp_tr.r_complete_cycle >= rsp_tr.ar_accept_cycle) ?
                 (rsp_tr.r_complete_cycle - rsp_tr.ar_accept_cycle) : 0;
    `uvm_info("XIP_SMOKE", $sformatf(
      "Completed XIP_TC_001 stimulus: ARADDR=0x%08h RDATA=0x%08h RRESP=%02b Latency=%0d ACLK seq_errors=%0d (final verdict deferred to qspi_xip_test::check_phase)",
      test_addr, (rsp_tr != null ? rsp_tr.data : 32'h0), (rsp_tr != null ? rsp_tr.resp : 2'bxx),
      lat_cycles, seq_error_count), UVM_LOW)
  endtask

  virtual task body();
    case (xip_case)
      "smoke", "xip_001", "XIP_TC_001", "xip_sanity_single_read": begin
        run_xip_smoke();
      end
      default: begin
        `uvm_fatal("XIP_CASE_UNKNOWN", $sformatf(
          "Unsupported +QSPI_XIP_CASE=%s (supported in CP3 smoke suite: smoke, xip_001, XIP_TC_001, xip_sanity_single_read)", xip_case))
      end
    endcase
  endtask

endclass : qspi_xip_base_vseq

`endif // QSPI_XIP_BASE_VSEQ_SV
