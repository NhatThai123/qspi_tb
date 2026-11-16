// =============================================================================
// Project: VNCHIP QSPI Controller Functional Verification
// File   : qspi_dma_base_vseq.sv
// Role   : Base Virtual Sequence for DMA Mode Verification (Group 4)
// Spec   : VNCHIP_QSPI_Controller_Specification_Rev1.1 & Spec Clarifications 1-5
// =============================================================================

`ifndef QSPI_DMA_BASE_VSEQ_SV
`define QSPI_DMA_BASE_VSEQ_SV

class qspi_dma_base_vseq extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(qspi_dma_base_vseq)
  `uvm_declare_p_sequencer(qspi_vsequencer)

  typedef apb_single_read_seq  #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) read_seq_t;
  typedef apb_single_write_seq #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) write_seq_t;

  bit allow_reset_abort, reset_aborted;
  int unsigned seq_error_count = 0;
  int unsigned start_sb_errors = 0;

  function new(string name = "qspi_dma_base_vseq");
    super.new(name);
  endfunction

  virtual task pre_body();
    if (p_sequencer == null || p_sequencer.cfg == null ||
        p_sequencer.apb_seqr == null || p_sequencer.ral_model == null)
      `uvm_fatal("QSPI_DMA_BIND", "DMA sequence requires the active APB virtual sequencer")
    start_sb_errors = p_sequencer.cfg.dma_sb_errors;
  endtask

  task set_expect_err(bit en);
    if (p_sequencer != null && p_sequencer.cfg != null)
      p_sequencer.cfg.dma_expect_err = en;
  endtask

  // ---------------------------------------------------------------------------
  // CSR Access Helpers
  // ---------------------------------------------------------------------------
  task read_csr(bit [11:0] address, output logic [31:0] data);
    read_seq_t s;
    if (allow_reset_abort && p_sequencer.cfg.clk_vif.rst_n !== 1'b1) reset_aborted = 1;
    if (reset_aborted) begin data = 0; return; end

    s = read_seq_t::type_id::create("dma_read");
    s.addr = address;
    s.prot = 0;
    s.start(p_sequencer.apb_seqr, this);

    if (s.result != null && s.result.reset_abort && allow_reset_abort) begin
      reset_aborted = 1; data = 0; return;
    end
    if (s.result == null || s.result.reset_abort || s.result.slverr !== 1'b0)
      `uvm_fatal("QSPI_DMA_APB", $sformatf("Cannot execute read at %03h", address))
    data = s.result.rdata;
  endtask

  task write_csr(bit [11:0] address, bit [31:0] data, bit [3:0] strb = 4'hf);
    write_seq_t s;
    if (allow_reset_abort && p_sequencer.cfg.clk_vif.rst_n !== 1'b1) reset_aborted = 1;
    if (reset_aborted) return;

    s = write_seq_t::type_id::create("dma_write");
    s.addr = address;
    s.data = data;
    s.strb = strb;
    s.prot = 0;
    s.start(p_sequencer.apb_seqr, this);

    if (s.result != null && s.result.reset_abort && allow_reset_abort) begin
      reset_aborted = 1; return;
    end
    if (s.result == null || s.result.reset_abort || s.result.slverr !== 1'b0)
      `uvm_fatal("QSPI_DMA_APB", $sformatf("Cannot execute write at %03h", address))
  endtask

  task wait_idle(output bit idle_ok);
    logic [31:0] status;
    int max_polls = 5000;
    idle_ok = 1'b0;
    do begin
      read_csr(QSPI_REG_STATUS, status);
      if (reset_aborted) return;
      if (!status[0]) begin
        idle_ok = 1'b1;
        return;
      end
      if (max_polls-- <= 0) begin
        seq_error_count++;
        `uvm_error("QSPI_DMA_TIMEOUT", "Controller timed out waiting for STATUS.BUSY == 0")
        return;
      end
    end while (status[0]); // STATUS.BUSY
  endtask

  // Per Spec Clarification 3: CMD_DONE is asserted only after both QSPI and DMA finish,
  // and must be checked alongside INT_STAT.ERR to determine success vs failure.
  task wait_dma_done(
    output bit done_success,
    input  bit expect_err = 0,
    input  int timeout_cycles = 100000,
    input  bit allow_tx_underrun = 0
  );
    logic [31:0] int_stat;
    bit saw_err = 0;
    int remaining = timeout_cycles;
    done_success = 0;
    if (p_sequencer != null && p_sequencer.cfg != null)
      p_sequencer.cfg.dma_expect_err = expect_err;
    while (remaining > 0) begin
      read_csr(QSPI_REG_INT_STAT, int_stat);
      if (reset_aborted) return;
      if ($isunknown(int_stat[2:0])) begin
        seq_error_count++;
        `uvm_error("DMA_INT_STAT_XZ", $sformatf("INT_STAT contains unknown (X/Z) bits: 0x%08h", int_stat))
      end
      if (int_stat[2] === 1'b1 && (!allow_tx_underrun || expect_err)) begin // INT_STAT.ERR (bit 2)
        logic [31:0] status_val;
        int drain_remaining;
        saw_err = 1;
        drain_remaining = (remaining < 20000) ? remaining : 20000;
        while (drain_remaining > 0) begin
          read_csr(QSPI_REG_STATUS, status_val);
          if (reset_aborted) return;
          if (status_val[0] === 1'b0) break;
          repeat (5) @(posedge p_sequencer.cfg.clk_vif.clk);
          drain_remaining -= 7;
        end
        done_success = 0;
        break;
      end
      if (!expect_err && int_stat[0] === 1'b1 && int_stat[1] === 1'b0) begin
        seq_error_count++;
        `uvm_error("DMA_CMD_DONE_EARLY", "CMD_DONE asserted before DMA_DONE in DMA mode (violates Spec 5.3)")
      end
      if (!expect_err && int_stat[2] === 1'b0 && int_stat[1] === 1'b1 && int_stat[0] === 1'b1) begin // DMA_DONE (bit 1) & CMD_DONE (bit 0) with ERR == 0
        done_success = 1;
        break;
      end
      repeat (10) @(posedge p_sequencer.cfg.clk_vif.clk);
      remaining -= 12; // 10 wait cycles + ~2 APB read cycles
    end

    if (expect_err) begin
      if (!saw_err) begin
        seq_error_count++;
        `uvm_error("DMA_ERR_MISS", $sformatf("Expected INT_STAT.ERR=1 on DMA error, but got INT_STAT=0x%08h", int_stat))
      end
    end else begin
      if (!done_success) begin
        seq_error_count++;
        `uvm_error("DMA_WAIT_TIMEOUT", $sformatf("DMA transfer did not complete cleanly (INT_STAT=0x%08h)", int_stat))
      end
    end
  endtask

  // ---------------------------------------------------------------------------
  // Memory Helpers: RAM (via AXI Slave Driver) and Flash (via Flash Slave Agent)
  // ---------------------------------------------------------------------------
  task write_ram_byte(bit [31:0] addr, bit [7:0] data);
    if (p_sequencer.axi_drv != null)
      p_sequencer.axi_drv.write_mem(addr, data);
  endtask

  function bit [7:0] read_ram_byte(bit [31:0] addr);
    if (p_sequencer.axi_drv != null)
      return p_sequencer.axi_drv.read_mem(addr);
    return 8'h00;
  endfunction

  task clear_ram();
    if (p_sequencer.axi_drv != null)
      p_sequencer.axi_drv.clear_mem();
  endtask

  task fill_ram_range(bit [31:0] base_addr, int unsigned len, bit [7:0] seed = 8'h10);
    for (int unsigned i = 0; i < len; i++) begin
      write_ram_byte(base_addr + i, 8'(seed + (i * 8'h13) + (i >> 2)));
    end
  endtask

  task write_flash_byte(bit [31:0] addr, bit [7:0] data);
    if (p_sequencer.flash_slave != null)
      p_sequencer.flash_slave.set_mem_byte(addr, data);
  endtask

  function bit [7:0] read_flash_byte(bit [31:0] addr);
    if (p_sequencer.flash_slave != null)
      return p_sequencer.flash_slave.get_mem_byte(addr);
    return 8'h00;
  endfunction

  task fill_flash_range(bit [31:0] base_addr, int unsigned len, bit [7:0] seed = 8'h20);
    for (int unsigned i = 0; i < len; i++) begin
      write_flash_byte(base_addr + i, 8'(seed + (i * 8'h17) + (i >> 2)));
    end
  endtask

  // ---------------------------------------------------------------------------
  // End-to-End Payload & Guard-Byte Self-Check Helpers (Spec Clarification 1)
  // ---------------------------------------------------------------------------
  task check_rx_data(
    input bit [31:0]   ram_addr,
    input bit [31:0]   flash_addr,
    input int unsigned len,
    input bit          incr_addr = 1,
    input bit          check_guard = 0,
    input bit [7:0]    guard_val = 8'hAA
  );
    int unsigned mismatches = 0;
    int          first_err_idx = -1;
    bit [7:0]    first_exp = 0, first_act = 0;

    if (incr_addr) begin
      for (int unsigned i = 0; i < len; i++) begin
        int unsigned word_idx;
        int unsigned word_bytes;
        bit [7:0] exp_b;
        bit [7:0] act_b;
        word_idx   = i / 4;
        word_bytes = ((word_idx * 4 + 4) <= len) ? 4 : (len - word_idx * 4);
        // rtl/qspi_controller.v:663,727-745 + rtl/dma.v:202 place RX bytes MSB-first, right-aligned for trailing tail.
        exp_b = read_flash_byte(flash_addr + word_idx * 4 + (word_bytes - 1 - (i % 4)));
        act_b = read_ram_byte(ram_addr + i);
        if (act_b !== exp_b) begin
          if (mismatches == 0) begin
            first_err_idx = int'(i);
            first_exp     = exp_b;
            first_act     = act_b;
          end
          mismatches++;
        end
      end
      if (check_guard && (len % 4 != 0)) begin
        int unsigned aligned_end = ((len + 3) / 4) * 4;
        for (int unsigned i = len; i < aligned_end; i++) begin
          bit [7:0] act_g = read_ram_byte(ram_addr + i);
          if (act_g !== guard_val) begin
            mismatches++;
            seq_error_count++;
            `uvm_error("DMA_RX_WSTRB_GUARD", $sformatf(
              "Unwritten byte lane corrupted at RAM[0x%08h] (offset %0d of len %0d): exp guard=0x%02h, got=0x%02h",
              ram_addr + i, i, len, guard_val, act_g))
          end
        end
      end
    end else begin
      // Fixed address mode (INCR_ADDR=0): last word transferred overwrites ram_addr[0..valid_in_last-1]
      int unsigned last_word_base = ((len - 1) / 4) * 4;
      int unsigned valid_in_last  = len - last_word_base;
      for (int unsigned b = 0; b < valid_in_last; b++) begin
        bit [7:0] exp_b = read_flash_byte(flash_addr + last_word_base + (valid_in_last - 1 - b));
        bit [7:0] act_b = read_ram_byte(ram_addr + b);
        if (act_b !== exp_b) begin
          if (mismatches == 0) begin
            first_err_idx = int'(b);
            first_exp     = exp_b;
            first_act     = act_b;
          end
          mismatches++;
        end
      end
    end

    if (mismatches > 0 && first_err_idx >= 0) begin
      seq_error_count++;
      `uvm_error("DMA_RX_E2E", $sformatf(
        "RX RAM[0x%08h] E2E check failed: %0d/%0d bytes mismatched (first diff at byte[%0d]: exp=0x%02h, got=0x%02h)",
        ram_addr, mismatches, len, first_err_idx, first_exp, first_act))
    end else if (mismatches == 0) begin
      `uvm_info("DMA_RX_E2E", $sformatf(
        "Verified RX E2E payload: %0d bytes from Flash[0x%08h] -> RAM[0x%08h] (incr=%0b, guard=%0b)",
        len, flash_addr, ram_addr, incr_addr, check_guard), UVM_LOW)
    end
  endtask

  task check_tx_data(
    input bit [31:0]   ram_addr,
    input bit [31:0]   flash_addr,
    input int unsigned len,
    input bit          incr_addr = 1
  );
    int unsigned mismatches = 0;
    int          first_err_idx = -1;
    bit [7:0]    first_exp = 0, first_act = 0;

    for (int unsigned i = 0; i < len; i++) begin
      int unsigned word_base;
      bit [31:0]   src_addr;
      bit [7:0]    exp_b;
      bit [7:0]    act_b;
      word_base = incr_addr ? ((i / 4) * 4) : 0;
      // rtl/dma.v:278 + rtl/qspi_controller.v:574 shift TX 32-bit words MSB-first starting at [31:24].
      src_addr = ram_addr + word_base + (3 - (i % 4));
      exp_b = read_ram_byte(src_addr);
      act_b = read_flash_byte(flash_addr + i);
      if (act_b !== exp_b) begin
        if (mismatches == 0) begin
          first_err_idx = int'(i);
          first_exp     = exp_b;
          first_act     = act_b;
        end
        mismatches++;
      end
    end
    if (mismatches > 0) begin
      seq_error_count++;
      `uvm_error("DMA_TX_E2E", $sformatf(
        "TX Flash[0x%08h] E2E check failed: %0d/%0d bytes mismatched (first diff at byte[%0d]: exp=0x%02h, got=0x%02h)",
        flash_addr, mismatches, len, first_err_idx, first_exp, first_act))
    end else begin
      `uvm_info("DMA_TX_E2E", $sformatf(
        "Verified TX E2E payload: %0d bytes from RAM[0x%08h] -> Flash[0x%08h] (incr=%0b)",
        len, ram_addr, flash_addr, incr_addr), UVM_LOW)
    end
  endtask

  task check_tx_trailing_guard(
    input bit [31:0]   flash_addr,
    input int unsigned len,
    input bit [7:0]    guard_val = 8'hAA
  );
    int unsigned aligned_end = ((len + 3) / 4) * 4;
    int unsigned tail_end    = aligned_end + 4;
    for (int unsigned i = len; i < tail_end; i++) begin
      bit [7:0] act_g = read_flash_byte(flash_addr + i);
      if (act_g !== guard_val) begin
        seq_error_count++;
        `uvm_error("DMA_TX_TRAILING_GUARD", $sformatf(
          "TX DMA overwrote trailing Flash byte at 0x%08h (offset %0d of len %0d): exp guard=0x%02h, got=0x%02h",
          flash_addr + i, i, len, guard_val, act_g))
      end
    end
  endtask

  // Single-Responsibility Checker for TC_DMA_RX_03 (dma_04):
  // Verifies AXI WSTRB partial-word byte masking in RAM:
  //   1. Active byte lanes [0 .. len-1] were written (updated from guard_val)
  //   2. Inactive upper byte lanes [len .. aligned_end-1] strictly retain guard_val
  task check_rx_wstrb_guard(
    input bit [31:0]   ram_addr,
    input int unsigned len,
    input bit [7:0]    guard_val = 8'hAA
  );
    int unsigned aligned_end = ((len + 3) / 4) * 4;
    int unsigned guard_errs  = 0;

    for (int unsigned i = 0; i < len; i++) begin
      bit [7:0] act_w = read_ram_byte(ram_addr + i);
      if (act_w === guard_val) begin
        guard_errs++;
        seq_error_count++;
        `uvm_error("DMA_RX_WSTRB_ACTIVE", $sformatf(
          "Active byte lane was NOT written at RAM[0x%08h] (offset %0d of len %0d): still guard=0x%02h",
          ram_addr + i, i, len, guard_val))
      end
    end

    for (int unsigned i = len; i < aligned_end; i++) begin
      bit [7:0] act_g = read_ram_byte(ram_addr + i);
      if (act_g !== guard_val) begin
        guard_errs++;
        seq_error_count++;
        `uvm_error("DMA_RX_WSTRB_GUARD", $sformatf(
          "Unwritten byte lane corrupted at RAM[0x%08h] (offset %0d of len %0d): exp guard=0x%02h, got=0x%02h",
          ram_addr + i, i, len, guard_val, act_g))
      end
    end

    if (guard_errs == 0) begin
      `uvm_info("DMA_RX_WSTRB", $sformatf(
        "Verified RX WSTRB byte-lane masking at RAM[0x%08h] for unaligned len=%0d (guard 0x%02h preserved on %0d upper bytes)",
        ram_addr, len, guard_val, aligned_end - len), UVM_LOW)
    end
  endtask

  // Single-Responsibility Checker for TC_DMA_RX_02 (dma_03):
  // Verifies Fixed Address Mode (INCR_ADDR=0) in RAM:
  //   1. Target fixed word [ram_addr .. ram_addr+3] was written
  //   2. Subsequent memory words [ram_addr+4 .. ram_addr+span-1] strictly retain guard_val
  task check_rx_fixed_addr_guard(
    input bit [31:0]   ram_addr,
    input int unsigned len,
    input bit [7:0]    guard_val = 8'hAA
  );
    int unsigned span       = (len > 4) ? len : 8;
    int unsigned fixed_errs = 0;

    for (int unsigned i = 0; i < 4; i++) begin
      bit [7:0] act_w = read_ram_byte(ram_addr + i);
      if (act_w === guard_val) begin
        fixed_errs++;
        seq_error_count++;
        `uvm_error("DMA_RX_FIXED_ACTIVE", $sformatf(
          "Fixed target word RAM[0x%08h+%0d] was not updated (still 0x%02h)", ram_addr, i, guard_val))
      end
    end

    for (int unsigned i = 4; i < span; i++) begin
      bit [7:0] act_g = read_ram_byte(ram_addr + i);
      if (act_g !== guard_val) begin
        fixed_errs++;
        seq_error_count++;
        `uvm_error("DMA_RX_FIXED_GUARD", $sformatf(
          "INCR_ADDR=0 incremented into adjacent memory RAM[0x%08h+%0d]: exp guard=0x%02h, got=0x%02h",
          ram_addr, i, guard_val, act_g))
      end
    end

    if (fixed_errs == 0) begin
      `uvm_info("DMA_RX_FIXED", $sformatf(
        "Verified RX Fixed Address Mode (INCR_ADDR=0) at RAM[0x%08h] for len=%0d (adjacent words untouched)",
        ram_addr, len), UVM_LOW)
    end
  endtask

  // ---------------------------------------------------------------------------
  // DMA Configuration & Trigger Helper
  // ---------------------------------------------------------------------------
  task start_dma(
    input bit        dir,              // 0: TX (RAM->Flash), 1: RX (Flash->RAM)
    input bit [31:0] mem_addr,         // AXI RAM address
    input bit [31:0] len,              // Transfer length in bytes
    input bit        incr_addr = 1,    // 1: Incrementing address, 0: Fixed address
    input bit [7:0]  opcode = (dir ? 8'h03 : 8'h02),
    input bit [31:0] flash_addr = 32'h0010_0000,
    input int unsigned addr_bytes = 3,
    input int unsigned cmd_lanes = 1,
    input int unsigned addr_lanes = 1,
    input int unsigned data_lanes = 1,
    input int unsigned dummy_cycles = 0,
    input bit [2:0]  clk_div = 0,
    input bit [1:0]  spi_mode = 0,
    input bit [1:0]  cs_delay = 0,
    input bit        lut_en = 0,
    input bit [1:0]  lut_idx = 0,
    input bit [4:0]  int_en = 5'h1F
  );
    logic [31:0] cfg_val, ctrl_val;
    bit idle_ok;

    wait_idle(idle_ok);
    if (!idle_ok || reset_aborted) return;

    // 1. Configure Chip-Select
    write_csr(QSPI_REG_CS_CTRL, {28'b0, cs_delay, 1'b0, 1'b1}); // CS_AUTO=1, CS_LEVEL=0

    // 2. Clear pending interrupts
    write_csr(QSPI_REG_INT_STAT, 32'h1F);
    write_csr(QSPI_REG_INT_EN, {27'b0, int_en}); // Configurable interrupt enable

    // 3. Configure Clock Divider
    write_csr(QSPI_REG_CLK_DIV, {29'b0, clk_div});

    // 4. Configure DMA Registers
    write_csr(QSPI_REG_DMA_ADDR, mem_addr);
    write_csr(QSPI_REG_DMA_LEN, len);
    write_csr(QSPI_REG_DMA_CFG, {26'b0, incr_addr, dir, 4'b0});

    // 5. Configure Command Registers
    cfg_val = 0;
    cfg_val[1:0]   = (cmd_lanes == 4) ? 2 : (cmd_lanes == 2) ? 1 : 0;
    cfg_val[3:2]   = (addr_lanes == 4) ? 2 : (addr_lanes == 2) ? 1 : 0;
    cfg_val[5:4]   = (data_lanes == 4) ? 2 : (data_lanes == 2) ? 1 : 0;
    cfg_val[7:6]   = (addr_bytes == 4) ? 2 : (addr_bytes == 3) ? 1 : 0;
    cfg_val[8]     = 1'b0; // Mode disable
    cfg_val[12:9]  = dummy_cycles[3:0];
    cfg_val[13]    = dir;  // Direction must match DMA_CFG per Clarification 5.5

    write_csr(QSPI_REG_CMD_ADDR, flash_addr);
    write_csr(QSPI_REG_CMD_LEN, len);

    // 6. Optional Command LUT programming (poison direct CSRs & inactive banks when lut_en=1)
    if (lut_en) begin
      bit [7:0] decoy_op = (opcode == 8'hA5) ? 8'h5A : 8'hA5;
      write_csr(QSPI_REG_CMD_CFG, cfg_val ^ 32'h0000_2000); // Flip DIR decoy in direct CMD_CFG
      write_csr(QSPI_REG_CMD_OP, {16'b0, 8'h00, decoy_op});
      write_csr(QSPI_REG_CMD_DUMMY, 32'h0000_0055);
      for (int b = 0; b < 4; b++) begin
        if (2'(b) == lut_idx) continue;
        write_csr(QSPI_REG_LUT_CTRL, {28'b0, 2'(b), 2'b00});
        write_csr(QSPI_REG_LUT_CFG, cfg_val ^ 32'h0000_2000);
        write_csr(QSPI_REG_LUT_OP, {16'b0, 8'h00, decoy_op});
        write_csr(QSPI_REG_LUT_DUMMY, 32'h0000_0055);
      end
      write_csr(QSPI_REG_LUT_CTRL, {28'b0, lut_idx, 2'b00});
      write_csr(QSPI_REG_LUT_CFG, cfg_val);
      write_csr(QSPI_REG_LUT_OP, {16'b0, 8'h00, opcode});
      write_csr(QSPI_REG_LUT_DUMMY, 32'h0);
      write_csr(QSPI_REG_LUT_CTRL, {28'b0, lut_idx, 2'b01}); // LUT_EN=1
    end else begin
      write_csr(QSPI_REG_CMD_CFG, cfg_val);
      write_csr(QSPI_REG_CMD_OP, {16'b0, 8'h00, opcode});
      write_csr(QSPI_REG_CMD_DUMMY, 32'h0);
      write_csr(QSPI_REG_LUT_CTRL, 32'h0);
    end

    // 7. Configure Flash responder configuration
    p_sequencer.cfg.flash_cfg_h.prepare_device_profile();
    p_sequencer.cfg.flash_cfg_h.cmd_lanes    = (cmd_lanes == 4) ? 2 : (cmd_lanes == 2) ? 1 : 0;
    p_sequencer.cfg.flash_cfg_h.addr_lanes   = (addr_lanes == 4) ? 2 : (addr_lanes == 2) ? 1 : 0;
    p_sequencer.cfg.flash_cfg_h.data_lanes   = (data_lanes == 4) ? 2 : (data_lanes == 2) ? 1 : 0;
    p_sequencer.cfg.flash_cfg_h.addr_bytes   = (addr_bytes == 4) ? 2 : (addr_bytes == 3) ? 1 : 0;
    p_sequencer.cfg.flash_cfg_h.dummy_cycles = 4'(dummy_cycles);
    p_sequencer.cfg.flash_cfg_h.dir          = dir;
    p_sequencer.cfg.flash_cfg_h.cpol         = spi_mode[1];
    p_sequencer.cfg.flash_cfg_h.cpha         = spi_mode[0];
    p_sequencer.cfg.flash_cfg_h.cs_delay     = cs_delay;
    p_sequencer.cfg.flash_cfg_h.payload_len     = len;

    // 8. Fire Trigger with DMA_EN = 1 and ENABLE = 1
    ctrl_val = 0;
    ctrl_val[0] = 1'b1; // ENABLE
    ctrl_val[1] = 1'b0; // XIP_EN = 0
    ctrl_val[2] = (cmd_lanes == 4 || addr_lanes == 4 || data_lanes == 4);
    ctrl_val[3] = spi_mode[1]; // CPOL
    ctrl_val[4] = spi_mode[0]; // CPHA
    ctrl_val[8] = 1'b1; // CMD_TRIGGER
    ctrl_val[9] = 1'b1; // DMA_EN

    write_csr(QSPI_REG_CTRL, ctrl_val);
  endtask

  task request_reset();
    p_sequencer.cfg.reset_request.trigger();
    wait (p_sequencer.cfg.clk_vif.rst_n === 1'b0);
    wait (p_sequencer.cfg.clk_vif.rst_n === 1'b1);
    repeat (5) @(posedge p_sequencer.cfg.clk_vif.clk);
  endtask

  task report_scenario_status(string tc_name);
    int unsigned sb_errs = (p_sequencer != null && p_sequencer.cfg != null) ?
                           (p_sequencer.cfg.dma_sb_errors - start_sb_errors) : 0;
    if (seq_error_count == 0 && sb_errs == 0)
      `uvm_info("DMA_TEST", $sformatf("[PASS] %s verified cleanly with 0 sequence/scoreboard errors", tc_name), UVM_LOW)
    else
      `uvm_error("DMA_TEST", $sformatf("[FAIL] %s failed with %0d sequence errors and %0d scoreboard errors",
                 tc_name, seq_error_count, sb_errs))
  endtask
endclass : qspi_dma_base_vseq

`endif // QSPI_DMA_BASE_VSEQ_SV
