// One PIO command. The APB sequencer serializes software accesses while the
// DUT and flash driver transfer independently on SCLK.
class qspi_pio_transfer_vseq extends qspi_pio_base_vseq;
  `uvm_object_utils(qspi_pio_transfer_vseq)
  qspi_pio_cmd cmd;
  logic [7:0] received_bytes[$];
  logic [31:0] final_interrupt_status, final_error_status;
  int unsigned tx_words_sent, rx_words_read;
  bit trigger_issued;

  function new(string name = "qspi_pio_transfer_vseq");
    super.new(name);
    cmd = qspi_pio_cmd::type_id::create("cmd");
  endfunction

  function bit [31:0] tx_word(int unsigned index);
    bit [31:0] value;
    value = 0;
    // rtl/qspi_controller.v:574 shifts shift_o[31:24] first (MSB-first per 32-bit word).
    for (int lane = 0; lane < 4 && 4*index+lane < cmd.tx_bytes.size(); lane++)
      value[8*(3-lane) +: 8] = cmd.tx_bytes[4*index+lane];
    return value;
  endfunction

  // Hooks allow directed reset/IRQ stimulus at a real FIFO access.
  virtual task before_fifo_access(bit write_direction);
  endtask

  task configure_cmd();
    logic [31:0] value;
    wait_idle();
    // Select automatic or manual CS per command configuration.
    write_csr(QSPI_REG_CS_CTRL, {28'b0, cmd.cs_delay, cmd.cs_level, cmd.cs_auto});
    // Establish a fresh event baseline. ERR_STAT is RO: no invented clear.
    write_csr(QSPI_REG_INT_STAT, 32'h1f);
    read_csr(QSPI_REG_INT_STAT, value);
    if (value[2:0] != 0)
      `uvm_fatal("QSPI_PIO_RECOVERY", "Completion/error latches did not clear before the next command")
    read_csr(QSPI_REG_ERR_STAT, value);
    if (value[2:0] != 0)
      `uvm_fatal("QSPI_PIO_RECOVERY", "Underlying error remains; perform specified clear/reset recovery")
    read_csr(QSPI_REG_FIFO_STAT, value);
    if (value[3:0] != cmd.preloaded_tx_words[3:0] || value[7:4] != 0)
      `uvm_fatal("QSPI_PIO_FIFO_BASELINE",
        $sformatf("Expected baseline TX_LEVEL=%0d RX_LEVEL=0 before command, got FIFO_STAT=0x%08h",
                  cmd.preloaded_tx_words, value))
    write_csr(QSPI_REG_CTRL, cmd.control_word());
    write_csr(QSPI_REG_INT_EN, {27'b0, cmd.interrupt_enable});
    write_csr(QSPI_REG_CLK_DIV, {29'b0, cmd.clk_div});
    // Every static source differs during LUT execution, including mode/dummy.
    // Rotate legal lane/address encodings instead of generating reserved values.
    value = cmd.format_word();
    if (cmd.use_lut) begin
      for (int f = 0; f < 4; f++) value[2*f +: 2] = 2'((int'(value[2*f +: 2]) + 1) % 3);
      value[8] = !value[8]; value[12:9] ^= 4'hf; value[13] = !value[13];
    end
    write_csr(QSPI_REG_CMD_CFG, value);
    write_csr(QSPI_REG_CMD_OP, {16'b0, (cmd.use_lut ? ~cmd.mode_value : cmd.mode_value),
      cmd.use_lut ? (cmd.opcode == 8'h03 ? 8'h02 : 8'h03) : cmd.opcode});
    write_csr(QSPI_REG_CMD_ADDR, cmd.address);
    write_csr(QSPI_REG_CMD_LEN, cmd.length);
    write_csr(QSPI_REG_CMD_DUMMY, cmd.use_lut ? (cmd.extra_dummy ^ 255) : cmd.extra_dummy);
    write_csr(QSPI_REG_LUT_CTRL, {28'b0, cmd.lut_index, 2'b00});
    if (cmd.use_lut) begin
      if (cmd.program_lut) begin
        write_csr(QSPI_REG_LUT_CFG, cmd.format_word());
        write_csr(QSPI_REG_LUT_OP, {16'b0, cmd.mode_value, cmd.opcode});
        write_csr(QSPI_REG_LUT_DUMMY, cmd.extra_dummy);
      end
      write_csr(QSPI_REG_LUT_CTRL, {28'b0, cmd.lut_index, 2'b01});
      read_csr(QSPI_REG_LUT_CFG, value);
      read_csr(QSPI_REG_LUT_OP, value);
      read_csr(QSPI_REG_LUT_DUMMY, value);
    end

    p_sequencer.cfg.flash_cfg_h.cmd_lanes=cmd.encode_lanes(cmd.cmd_lanes);
    p_sequencer.cfg.flash_cfg_h.addr_lanes=cmd.encode_lanes(cmd.addr_lanes);
    p_sequencer.cfg.flash_cfg_h.data_lanes=cmd.encode_lanes(cmd.data_lanes);
    p_sequencer.cfg.flash_cfg_h.addr_bytes=2'(cmd.addr_bytes==4 ? 2 : cmd.addr_bytes==3 ? 1 : 0);
    p_sequencer.cfg.flash_cfg_h.mode_en=cmd.mode_enable;
    p_sequencer.cfg.flash_cfg_h.dummy_cycles=4'(cmd.dummy_cycles);
    p_sequencer.cfg.flash_cfg_h.extra_dummy=8'(cmd.extra_dummy);
    p_sequencer.cfg.flash_cfg_h.dir=cmd.read_direction;
    p_sequencer.cfg.flash_cfg_h.cpol=cmd.cpol;
    p_sequencer.cfg.flash_cfg_h.cpha=cmd.cpha;
    p_sequencer.cfg.flash_cfg_h.payload_len=cmd.length;
    p_sequencer.cfg.flash_cfg_h.cs_delay=cmd.cs_delay;
    p_sequencer.cfg.flash_cfg_h.read_bytes.delete();
    if (cmd.use_device_model) begin
      p_sequencer.cfg.flash_cfg_h.response_source = qspi_cfg::DEVICE_MODEL;
    end else begin
      if (cmd.flash_bytes.size() > 0) begin
        p_sequencer.cfg.flash_cfg_h.response_source = qspi_cfg::OVERRIDE_BUFFER;
        foreach (cmd.flash_bytes[i])
          p_sequencer.cfg.flash_cfg_h.read_bytes.push_back(cmd.flash_bytes[i]);
      end else begin
        p_sequencer.cfg.flash_cfg_h.response_source = qspi_cfg::DEVICE_MODEL;
      end
      if (cmd.read_direction && cmd.flash_bytes.size() > 0 && p_sequencer.flash_slave != null) begin
        bit [31:0] eff_addr;
        eff_addr = (cmd.addr_bytes == 3) ? (cmd.address & 32'h00FF_FFFF) :
                   (cmd.addr_bytes == 0) ? 32'h0 : cmd.address;
        foreach (cmd.flash_bytes[i])
          p_sequencer.flash_slave.set_mem_byte(eff_addr + i, cmd.flash_bytes[i]);
      end
    end
  endtask

  task execute_cmd();
    logic [31:0] fifo_status, interrupts, status, value;
    int unsigned tx_words, rx_words, available;
    bit terminated, completion_seen;
    completion_seen = 0;
    configure_cmd();
    if (reset_aborted) return;
    tx_words = (cmd.tx_bytes.size() + 3) / 4;
    rx_words = (cmd.length / 4) + ((cmd.length % 4) != 0);
    tx_words_sent = cmd.preloaded_tx_words;
    // Preload at most the specified FIFO capacity (4 x 32 bits).
    if (!cmd.read_direction && cmd.service_tx)
      while (tx_words_sent < tx_words && tx_words_sent < 4) begin
        before_fifo_access(1);
        if (reset_aborted) return;
        write_csr(QSPI_REG_WRITE_TX, tx_word(tx_words_sent));
        if (reset_aborted) return;
        tx_words_sent++;
      end
    if (reset_aborted) return;

    // Send expected stimulus intent to Scoreboard via dedicated TLM port
    begin
      qspi_cmd_intent intent;
      intent = qspi_cmd_intent::type_id::create("intent");
      intent.expect_error      = cmd.expect_error;
      intent.required_err_bits = cmd.required_err_bits;
      intent.any_err_bits      = cmd.any_err_bits;
      intent.allow_no_serial   = cmd.allow_no_serial;
      intent.flash_bytes       = cmd.flash_bytes;
      p_sequencer.cmd_intent_ap.write(intent);
    end
    write_csr(QSPI_REG_CTRL, cmd.control_word() | 32'h100);
    trigger_issued = !reset_aborted;

    forever begin
      if (reset_aborted) return;
      read_csr(QSPI_REG_FIFO_STAT, fifo_status);
      if (reset_aborted) return;
      if (fifo_status[3:0] > 4 || fifo_status[7:4] > 4)
        `uvm_fatal("QSPI_PIO_FIFO_PROGRESS", "Reported FIFO level exceeds capacity")
      if (!cmd.read_direction && cmd.service_tx) begin
        available = 4 - int'(fifo_status[3:0]);
        while (available != 0 && tx_words_sent < tx_words) begin
          before_fifo_access(1);
          if (reset_aborted) return;
          write_csr(QSPI_REG_WRITE_TX, tx_word(tx_words_sent));
          if (reset_aborted) return;
          tx_words_sent++;
          available--;
        end
      end
      if (cmd.read_direction && cmd.service_rx && (!cmd.rx_drain_after_done || completion_seen)) begin
        available = int'(fifo_status[7:4]);
        while (available != 0 && rx_words_read < rx_words) begin
          before_fifo_access(0);
          if (reset_aborted) return;
          read_csr(QSPI_REG_READ_RX, value);
          if (reset_aborted) return;
          begin
            int unsigned rem_bytes;
            int unsigned word_bytes;
            rem_bytes  = cmd.length - received_bytes.size();
            word_bytes = (rem_bytes < 4) ? rem_bytes : 4;
            // rtl/qspi_controller.v:663,727-745 packs RX bytes MSB-first, right-aligned for partial trailing words.
            for (int lane = 0; lane < word_bytes; lane++)
              received_bytes.push_back(value[8*(word_bytes - 1 - lane) +: 8]);
          end
          rx_words_read++;
          available--;
        end
      end
      read_csr(QSPI_REG_STATUS, status); // Exercise passive BUSY checks during streaming.
      read_csr(QSPI_REG_INT_STAT, interrupts);
      final_interrupt_status = interrupts;
      completion_seen |= interrupts[0];
      terminated = interrupts[0] || interrupts[2];
      if (terminated) begin
        read_csr(QSPI_REG_ERR_STAT, final_error_status);
        read_csr(QSPI_REG_STATUS, status);
        if (!status[0] && (interrupts[2] || cmd.expect_error ||
            (cmd.read_direction ? rx_words_read == rx_words : tx_words_sent == tx_words)))
          break;
      end
    end

    if (p_sequencer.cfg.clk_vif.rst_n !== 1'b1) begin
      if (allow_reset_abort) begin reset_aborted = 1; return; end
      `uvm_fatal("QSPI_PIO_UNEXPECTED_RESET", "Reset interrupted a non-reset scenario")
    end
    read_csr(QSPI_REG_CTRL, value); // Passive checker validates auto-clear.
    read_csr(QSPI_REG_ERR_STAT, final_error_status);
    read_csr(QSPI_REG_INT_STAT, final_interrupt_status);

    `uvm_info("QSPI_PIO_CMD", $sformatf(
      "opcode=%02h address=%08h length=%0d RX=%0d TX-words=%0d SPI-mode=%0d DIV=%0d LUT=%0b/%0d INT=%02h ERR=%01h",
      cmd.opcode, cmd.address, cmd.length, received_bytes.size(), tx_words_sent,
      {cmd.cpol, cmd.cpha}, cmd.clk_div, cmd.use_lut, cmd.lut_index,
      final_interrupt_status[4:0], final_error_status[2:0]), UVM_MEDIUM)
  endtask

  function int unsigned calc_timeout_cycles();
    int unsigned sclk_period;
    int unsigned frame_sclk_edges;
    int unsigned budget;
    int unsigned cfg_budget;
    sclk_period = (cmd.clk_div == 0) ? 1 : (1 << cmd.clk_div);
    frame_sclk_edges = ((8 + cmd.cmd_lanes - 1) / cmd.cmd_lanes) +
                       ((cmd.addr_bytes * 8 + cmd.addr_lanes - 1) / cmd.addr_lanes) +
                       (cmd.mode_enable ? ((8 + cmd.addr_lanes - 1) / cmd.addr_lanes) : 0) +
                       cmd.dummy_cycles + cmd.extra_dummy +
                       ((cmd.length * 8 + cmd.data_lanes - 1) / cmd.data_lanes) +
                       int'(cmd.cs_delay) + 32;
    if (cmd.expect_error)
      frame_sclk_edges += 2048; // Include full ~2000-SCLK timeout error path
    budget = (frame_sclk_edges * sclk_period) + 65536 + (cmd.length * 4);
    cfg_budget = p_sequencer.cfg.transaction_timeout_cycles;
    return (budget > cfg_budget) ? budget : cfg_budget;
  endfunction

  virtual task body();
    bit finished;
    int unsigned eff_timeout_cycles;
    if (cmd == null) `uvm_fatal("QSPI_PIO_STIMULUS", "Missing PIO command")
    cmd.validate();
    allow_reset_abort = cmd.reset_abort_allowed;
    reset_aborted = 0;
    trigger_issued = 0;
    received_bytes.delete();
    tx_words_sent = 0; rx_words_read = 0;
    final_interrupt_status = 0; final_error_status = 0;
    finished = 0;
    eff_timeout_cycles = calc_timeout_cycles();
    fork
      begin : isolated_cmd
        fork
          begin execute_cmd(); finished = 1; end
          repeat (eff_timeout_cycles)
            @(posedge p_sequencer.cfg.clk_vif.clk);
        join_any
        disable fork;
      end
    join
    if (!finished)
      `uvm_fatal("QSPI_PIO_SEQUENCE_TIMEOUT", $sformatf(
        "PIO command exceeded its configured execution deadline (%0d PCLK cycles)", eff_timeout_cycles))
    if (reset_aborted)
      `uvm_info("QSPI_PIO_RESET_ABORT", "PIO stimulus retired after the intentional reset", UVM_MEDIUM)
  endtask
endclass
