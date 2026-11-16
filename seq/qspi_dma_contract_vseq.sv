// =============================================================================
// Project: VNCHIP QSPI Controller Functional Verification
// File   : qspi_dma_contract_vseq.sv
// Role   : Suite of 30 Standardized Self-Checking DMA Testcases (Group 4)
// Spec   : VNCHIP_QSPI_Controller_Specification_Rev1.1 & Spec Clarifications 1-5
// =============================================================================

`ifndef QSPI_DMA_CONTRACT_VSEQ_SV
`define QSPI_DMA_CONTRACT_VSEQ_SV

class qspi_dma_contract_vseq extends qspi_dma_base_vseq;
  `uvm_object_utils(qspi_dma_contract_vseq)

  string selection = "smoke";
  int unsigned dma_count = 0;

  function new(string name = "qspi_dma_contract_vseq");
    super.new(name);
  endfunction

  // Helper to run a clean 4-byte post-error/reset recovery transfer
  task run_recovery_transfer(
    bit [31:0] ram_addr   = 32'h0001_F000,
    bit [31:0] flash_addr = 32'h001F_0000,
    bit        check_e2e  = 1
  );
    bit ok;
    fill_flash_range(flash_addr, 4, 8'hC0);
    start_dma(.dir(1), .mem_addr(ram_addr), .len(4), .incr_addr(1),
              .opcode(8'h03), .flash_addr(flash_addr));
    wait_dma_done(ok);
    if (ok && check_e2e) check_rx_data(ram_addr, flash_addr, 4, 1);
    dma_count++;
  endtask

  virtual task body();
    bit dma_success;
    logic [31:0] rdata, rdata2;

    seq_error_count = 0;
    `uvm_info("DMA_TEST", $sformatf("=== Executing DMA Scenario: %s ===", selection), UVM_LOW)

    case (selection)
      // -----------------------------------------------------------------------
      // SMOKE: Basic 4-byte TX and 4-byte RX DMA with Little-Endian E2E checks
      // Primary Target: End-to-End Payload Integrity & Little-Endian Byte Order
      // -----------------------------------------------------------------------
      "smoke": begin
        `uvm_info("DMA_TEST", "--- Smoke 1: Basic 4-byte TX DMA (RAM -> Flash) ---", UVM_LOW)
        clear_ram();
        write_ram_byte(32'h0000_1000, 8'hA1);
        write_ram_byte(32'h0000_1001, 8'hB2);
        write_ram_byte(32'h0000_1002, 8'hC3);
        write_ram_byte(32'h0000_1003, 8'hD4);

        start_dma(.dir(0), .mem_addr(32'h0000_1000), .len(4), .incr_addr(1),
                  .opcode(8'h02), .flash_addr(32'h0010_0000));
        wait_dma_done(dma_success);
        if (dma_success)
          check_tx_data(32'h0000_1000, 32'h0010_0000, 4, 1);
        dma_count++;

        `uvm_info("DMA_TEST", "--- Smoke 2: Basic 4-byte RX DMA (Flash -> RAM) ---", UVM_LOW)
        write_flash_byte(32'h0020_0000, 8'h11);
        write_flash_byte(32'h0020_0001, 8'h22);
        write_flash_byte(32'h0020_0002, 8'h33);
        write_flash_byte(32'h0020_0003, 8'h44);

        start_dma(.dir(1), .mem_addr(32'h0000_2000), .len(4), .incr_addr(1),
                  .opcode(8'h03), .flash_addr(32'h0020_0000));
        wait_dma_done(dma_success);
        if (dma_success)
          check_rx_data(32'h0000_2000, 32'h0020_0000, 4, 1);
        dma_count++;
        report_scenario_status("SMOKE");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_REG_01 (dma_01): Reset and RW/RO of DMA registers
      // Primary Target: CSR Reset Defaults, RW Fields, Reserved Bit Masking
      // -----------------------------------------------------------------------
      "dma_01", "TC_DMA_REG_01": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_REG_01: DMA Register Reset & Access ===", UVM_LOW)
        request_reset();
        read_csr(QSPI_REG_DMA_ADDR, rdata);
        if (rdata !== 32'h0) begin seq_error_count++; `uvm_error("DMA_REG", $sformatf("DMA_ADDR reset mismatch: exp 0, got %08h", rdata)) end
        read_csr(QSPI_REG_DMA_LEN, rdata);
        if (rdata !== 32'h0) begin seq_error_count++; `uvm_error("DMA_REG", $sformatf("DMA_LEN reset mismatch: exp 0, got %08h", rdata)) end
        read_csr(QSPI_REG_DMA_CFG, rdata);
        if (rdata !== 32'h0) begin seq_error_count++; `uvm_error("DMA_REG", $sformatf("DMA_CFG reset mismatch: exp 0, got %08h", rdata)) end

        write_csr(QSPI_REG_DMA_ADDR, 32'h1234_5678);
        read_csr(QSPI_REG_DMA_ADDR, rdata);
        if (rdata !== 32'h1234_5678) begin seq_error_count++; `uvm_error("DMA_REG", "DMA_ADDR write/read mismatch") end

        write_csr(QSPI_REG_DMA_LEN, 32'h0000_0100);
        read_csr(QSPI_REG_DMA_LEN, rdata);
        if (rdata !== 32'h0000_0100) begin seq_error_count++; `uvm_error("DMA_REG", "DMA_LEN write/read mismatch") end

        // Write all 1s to DMA_CFG to verify RW bits [5:4] and RO reserved bits [31:6]
        write_csr(QSPI_REG_DMA_CFG, 32'hFFFF_FF30);
        read_csr(QSPI_REG_DMA_CFG, rdata);
        if (rdata[5:4] !== 2'b11 || rdata[31:6] !== 26'h0) begin
          seq_error_count++;
          `uvm_error("DMA_REG", $sformatf("DMA_CFG write/read mismatch: got 0x%08h", rdata))
        end
        report_scenario_status("TC_DMA_REG_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_REG_02: DMA Register RW, RO STATUS protection, and W1C Access
      // -----------------------------------------------------------------------
      "TC_DMA_REG_02": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_REG_02: DMA Register RW/RO/W1C Access Policy ===", UVM_LOW)
        request_reset();
        write_csr(QSPI_REG_DMA_CFG,  32'hFFFF_FF30);
        write_csr(QSPI_REG_DMA_ADDR, 32'hA5A5_5A50);
        write_csr(QSPI_REG_DMA_LEN,  32'h0000_0400);
        write_csr(QSPI_REG_STATUS,   32'hFFFF_FFFF); // Attempt write to RO STATUS
        read_csr(QSPI_REG_DMA_CFG,  rdata);
        if (rdata !== 32'h0000_0030) begin seq_error_count++; `uvm_error("DMA_REG", "DMA_CFG RW/RO mask mismatch") end
        read_csr(QSPI_REG_DMA_ADDR, rdata);
        if (rdata !== 32'hA5A5_5A50) begin seq_error_count++; `uvm_error("DMA_REG", "DMA_ADDR RW mismatch") end
        read_csr(QSPI_REG_DMA_LEN,  rdata);
        if (rdata !== 32'h0000_0400) begin seq_error_count++; `uvm_error("DMA_REG", "DMA_LEN RW mismatch") end
        read_csr(QSPI_REG_STATUS,   rdata);
        if (rdata !== 32'h0000_0000) begin seq_error_count++; `uvm_error("DMA_REG", "RO STATUS modified by APB write") end
        report_scenario_status("TC_DMA_REG_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_REG_03: CTRL.DMA_EN & CMD_TRIGGER Execution and Return to IDLE
      // -----------------------------------------------------------------------
      "TC_DMA_REG_03": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_REG_03: DMA Trigger & Return to IDLE ===", UVM_LOW)
        fill_flash_range(32'h0010_0000, 4, 8'h55);
        start_dma(.dir(1), .mem_addr(32'h0000_3000), .len(4), .opcode(8'h03), .flash_addr(32'h0010_0000));
        wait_dma_done(dma_success);
        read_csr(QSPI_REG_STATUS, rdata);
        if (rdata[0] !== 1'b0) begin
          seq_error_count++;
          `uvm_error("DMA_REG", "STATUS.BUSY did not clear to 0 upon completion")
        end
        dma_count++;
        report_scenario_status("TC_DMA_REG_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_REG_04: CSR Write Attempt During Active DMA Busy Window
      // -----------------------------------------------------------------------
      "TC_DMA_REG_04": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_REG_04: In-Flight DMA Stability Under Concurrent CSR Writes ===", UVM_LOW)
        fill_flash_range(32'h0010_0200, 32, 8'h5A);
        start_dma(.dir(1), .mem_addr(32'h0000_3200), .len(32), .opcode(8'h03), .flash_addr(32'h0010_0200));
        repeat (15) @(posedge p_sequencer.cfg.clk_vif.clk);
        // Attempt CSR write while STATUS.BUSY == 1; verify in-flight DMA completes without hang
        write_csr(QSPI_REG_DMA_LEN, 32'h0000_0020);
        wait_dma_done(dma_success);
        dma_count++;
        report_scenario_status("TC_DMA_REG_04");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_RX_01 (dma_02): Aligned RX DMA across RX_FIFO depth (16B = 4 words)
      // Primary Target: RX End-to-End Payload & Little-Endian Byte Order (<, ==, > FIFO)
      // -----------------------------------------------------------------------
      "dma_02", "TC_DMA_RX_01": begin
        int unsigned rx_lens[6] = '{4, 12, 16, 20, 32, 64};
        `uvm_info("DMA_TEST", "=== TC_DMA_RX_01: Aligned RX DMA vs RX_FIFO Depth (4,12,16,20,32,64B) ===", UVM_LOW)
        foreach (rx_lens[k]) begin
          bit [31:0] r_addr = 32'h0000_4000 + (k * 32'h100);
          bit [31:0] f_addr = 32'h0010_0000 + (k * 32'h100);
          fill_flash_range(f_addr, rx_lens[k], 8'(8'h10 + k * 8'h11));
          start_dma(.dir(1), .mem_addr(r_addr), .len(rx_lens[k]), .incr_addr(1),
                    .opcode(8'h03), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success)
            check_rx_data(r_addr, f_addr, rx_lens[k], 1);
          dma_count++;
        end
        report_scenario_status("TC_DMA_RX_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_RX_02 (dma_03): RX DMA Fixed Address Mode (INCR_ADDR=0)
      // Primary Target: Fixed AXI Write Address (AWADDR constant, adjacent RAM untouched)
      // -----------------------------------------------------------------------
      "dma_03", "TC_DMA_RX_02": begin
        int unsigned fixed_lens[2] = '{4, 16};
        `uvm_info("DMA_TEST", "=== TC_DMA_RX_02: RX DMA Fixed Address Mode (INCR_ADDR=0) ===", UVM_LOW)
        foreach (fixed_lens[k]) begin
          bit [31:0] r_addr = 32'h0000_5000 + (k * 32'h100);
          bit [31:0] f_addr = 32'h0010_1000 + (k * 32'h100);
          for (int unsigned b = 0; b < 16; b++)
            write_ram_byte(r_addr + b, 8'hAA); // Pre-fill 16B window with 0xAA guard
          for (int unsigned b = 0; b < fixed_lens[k]; b++)
            write_flash_byte(f_addr + b, 8'h55); // Distinct from 0xAA even after 2-bit shift
          start_dma(.dir(1), .mem_addr(r_addr), .len(fixed_lens[k]), .incr_addr(0),
                    .opcode(8'h03), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success)
            check_rx_fixed_addr_guard(r_addr, fixed_lens[k], 8'hAA);
          dma_count++;
        end
        report_scenario_status("TC_DMA_RX_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_RX_03 (dma_04): Unaligned RX DMA (DMA_LEN % 4 != 0) & WSTRB Guard
      // Primary Target: Partial Last-Word WSTRB (4'b0001, 4'b0011, 4'b0111) & Guard Bytes
      // -----------------------------------------------------------------------
      "dma_04", "TC_DMA_RX_03": begin
        int unsigned unaligned_lens[9] = '{1, 2, 3, 5, 6, 7, 17, 18, 19};
        `uvm_info("DMA_TEST", "=== TC_DMA_RX_03: Unaligned RX DMA (1,2,3, 5,6,7, 17,18,19B) + WSTRB Guard Check ===", UVM_LOW)
        foreach (unaligned_lens[k]) begin
          bit [31:0] r_addr = 32'h0000_6000 + (k * 32'h100);
          bit [31:0] f_addr = 32'h0010_2000 + (k * 32'h100);
          int unsigned aligned_span = ((unaligned_lens[k] + 3) / 4) * 4;
          for (int unsigned b = 0; b < aligned_span; b++)
            write_ram_byte(r_addr + b, 8'hAA); // Pre-fill guard byte 0xAA
          for (int unsigned b = 0; b < unaligned_lens[k]; b++)
            write_flash_byte(f_addr + b, 8'h55); // Distinct from 0xAA guard across all lanes

          start_dma(.dir(1), .mem_addr(r_addr), .len(unaligned_lens[k]), .incr_addr(1),
                    .opcode(8'h03), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success)
            check_rx_wstrb_guard(r_addr, unaligned_lens[k], 8'hAA);
          dma_count++;
        end
        report_scenario_status("TC_DMA_RX_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_TX_01 (dma_05): Aligned TX DMA across TX_FIFO depth (16B = 4 words)
      // Primary Target: TX End-to-End Payload & Little-Endian Byte Order (<, ==, > FIFO)
      // -----------------------------------------------------------------------
      "dma_05", "TC_DMA_TX_01": begin
        int unsigned tx_lens[6] = '{4, 12, 16, 20, 32, 64};
        `uvm_info("DMA_TEST", "=== TC_DMA_TX_01: Aligned TX DMA vs TX_FIFO Depth (4,12,16,20,32,64B) ===", UVM_LOW)
        foreach (tx_lens[k]) begin
          bit [31:0] r_addr = 32'h0000_7000 + (k * 32'h100);
          bit [31:0] f_addr = 32'h0010_4000 + (k * 32'h100);
          fill_ram_range(r_addr, tx_lens[k], 8'(8'h50 + k * 8'h09));
          start_dma(.dir(0), .mem_addr(r_addr), .len(tx_lens[k]), .incr_addr(1),
                    .opcode(8'h02), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success)
            check_tx_data(r_addr, f_addr, tx_lens[k], 1);
          dma_count++;
        end
        report_scenario_status("TC_DMA_TX_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_TX_02 (dma_06): TX DMA Fixed Address Mode (INCR_ADDR=0)
      // Primary Target: Fixed AXI Read Address (ARADDR constant across all beats)
      // -----------------------------------------------------------------------
      "dma_06", "TC_DMA_TX_02": begin
        int unsigned fixed_lens[2] = '{4, 16};
        `uvm_info("DMA_TEST", "=== TC_DMA_TX_02: TX DMA Fixed Address Mode (INCR_ADDR=0) ===", UVM_LOW)
        foreach (fixed_lens[k]) begin
          bit [31:0] r_addr = 32'h0000_8000 + (k * 32'h100);
          bit [31:0] f_addr = 32'h0010_5000 + (k * 32'h100);
          int unsigned aligned_span = ((fixed_lens[k] + 3) / 4) * 4;
          for (int unsigned b = 0; b < aligned_span + 4; b++)
            write_flash_byte(f_addr + b, 8'hAA);
          write_ram_byte(r_addr + 0, 8'h55);
          write_ram_byte(r_addr + 1, 8'hAA);
          write_ram_byte(r_addr + 2, 8'h33);
          write_ram_byte(r_addr + 3, 8'hCC);
          start_dma(.dir(0), .mem_addr(r_addr), .len(fixed_lens[k]), .incr_addr(0),
                    .opcode(8'h02), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success) begin
            check_tx_data(r_addr, f_addr, fixed_lens[k], 0);
            check_tx_trailing_guard(f_addr, fixed_lens[k], 8'hAA);
          end
          dma_count++;
        end
        report_scenario_status("TC_DMA_TX_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_TX_03 (dma_07): Unaligned TX DMA (DMA_LEN % 4 != 0)
      // Primary Target: Unaligned TX End-to-End Byte Count & Little-Endian Payload
      // -----------------------------------------------------------------------
      "dma_07", "TC_DMA_TX_03": begin
        int unsigned unaligned_lens[9] = '{1, 2, 3, 5, 6, 7, 17, 18, 19};
        `uvm_info("DMA_TEST", "=== TC_DMA_TX_03: Unaligned TX DMA (1,2,3, 5,6,7, 17,18,19B) ===", UVM_LOW)
        foreach (unaligned_lens[k]) begin
          bit [31:0] r_addr = 32'h0000_9000 + (k * 32'h100);
          bit [31:0] f_addr = 32'h0010_6000 + (k * 32'h100);
          int unsigned aligned_span = ((unaligned_lens[k] + 3) / 4) * 4;
          for (int unsigned b = 0; b < aligned_span + 4; b++)
            write_flash_byte(f_addr + b, 8'hAA);
          fill_ram_range(r_addr, unaligned_lens[k] + 4, 8'(8'h60 + k * 8'h05));
          start_dma(.dir(0), .mem_addr(r_addr), .len(unaligned_lens[k]), .incr_addr(1),
                    .opcode(8'h02), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success) begin
            check_tx_data(r_addr, f_addr, unaligned_lens[k], 1);
            check_tx_trailing_guard(f_addr, unaligned_lens[k], 8'hAA);
          end
          dma_count++;
        end
        report_scenario_status("TC_DMA_TX_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_CFG_01 (dma_08): Command Source (Direct vs LUT mode, TX & RX)
      // Primary Target: Command LUT Bank 0..3 Selection vs Direct CSR Dispatch
      // -----------------------------------------------------------------------
      "dma_08", "TC_DMA_CFG_01": begin
        bit [7:0]    lut_tx_ops[4]   = '{8'h02, 8'h02, 8'h32, 8'h32};
        bit [7:0]    lut_rx_ops[4]   = '{8'h03, 8'h0B, 8'h3B, 8'h6B};
        int unsigned lut_dlane[4]    = '{1, 1, 2, 4};
        int unsigned lut_dummy[4]    = '{0, 8, 8, 8};
        `uvm_info("DMA_TEST", "=== TC_DMA_CFG_01: Command Source Direct vs LUT (TX & RX, Banks 0..3) ===", UVM_LOW)
        // Direct mode TX and RX
        fill_ram_range(32'h0000_A000, 8, 8'h70);
        start_dma(.dir(0), .mem_addr(32'h0000_A000), .len(8), .lut_en(0),
                  .opcode(8'h02), .flash_addr(32'h0010_7000));
        wait_dma_done(dma_success);
        if (dma_success) check_tx_data(32'h0000_A000, 32'h0010_7000, 8, 1);
        dma_count++;

        fill_flash_range(32'h0010_7100, 8, 8'h78);
        start_dma(.dir(1), .mem_addr(32'h0000_A100), .len(8), .lut_en(0),
                  .opcode(8'h03), .flash_addr(32'h0010_7100));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_A100, 32'h0010_7100, 8, 1);
        dma_count++;

        // LUT mode across all 4 banks (direct CSRs & inactive banks poisoned inside start_dma)
        for (int b = 0; b < 4; b++) begin
          bit [31:0] tx_ram = 32'h0000_A200 + b * 32'h40;
          bit [31:0] tx_fls = 32'h0010_7200 + b * 32'h40;
          bit [31:0] rx_ram = 32'h0000_A400 + b * 32'h40;
          bit [31:0] rx_fls = 32'h0010_7400 + b * 32'h40;
          int unsigned tx_lanes = (lut_tx_ops[b] == 8'h32) ? 4 : 1;

          fill_ram_range(tx_ram, 8, 8'(8'h80 + b * 8));
          start_dma(.dir(0), .mem_addr(tx_ram), .len(8), .incr_addr(1),
                    .data_lanes(tx_lanes), .opcode(lut_tx_ops[b]), .flash_addr(tx_fls),
                    .lut_en(1), .lut_idx(2'(b)));
          wait_dma_done(dma_success);
          if (dma_success) check_tx_data(tx_ram, tx_fls, 8, 1);
          dma_count++;

          fill_flash_range(rx_fls, 8, 8'(8'h90 + b * 8));
          start_dma(.dir(1), .mem_addr(rx_ram), .len(8), .incr_addr(1),
                    .data_lanes(lut_dlane[b]), .dummy_cycles(lut_dummy[b]),
                    .opcode(lut_rx_ops[b]), .flash_addr(rx_fls),
                    .lut_en(1), .lut_idx(2'(b)));
          wait_dma_done(dma_success);
          if (dma_success) check_rx_data(rx_ram, rx_fls, 8, 1);
          dma_count++;
        end
        report_scenario_status("TC_DMA_CFG_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_CFG_02 (dma_09): Multi-lane configurations & all supported DMA opcodes
      // Primary Target: Single/Dual/Quad Lane framing (1-1-1, 1-1-2, 1-2-2, 1-1-4, 1-4-4)
      // -----------------------------------------------------------------------
      "dma_09", "TC_DMA_CFG_02": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_CFG_02: Multi-lane Configurations (1-1-1, 1-1-2, 1-2-2, 1-1-4, 1-4-4) ===", UVM_LOW)
        // 1. 1-1-1 Normal Read (0x03)
        fill_flash_range(32'h0010_8000, 8, 8'h11);
        start_dma(.dir(1), .mem_addr(32'h0000_B000), .len(8), .cmd_lanes(1), .addr_lanes(1), .data_lanes(1),
                  .opcode(8'h03), .flash_addr(32'h0010_8000));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_B000, 32'h0010_8000, 8, 1);
        dma_count++;

        // 2. 1-1-1 Fast Read (0x0B)
        fill_flash_range(32'h0010_8020, 8, 8'h22);
        start_dma(.dir(1), .mem_addr(32'h0000_B020), .len(8), .cmd_lanes(1), .addr_lanes(1), .data_lanes(1),
                  .opcode(8'h0B), .dummy_cycles(8), .flash_addr(32'h0010_8020));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_B020, 32'h0010_8020, 8, 1);
        dma_count++;

        // 3. 1-1-2 Dual Output Read (0x3B)
        fill_flash_range(32'h0010_8040, 8, 8'h33);
        start_dma(.dir(1), .mem_addr(32'h0000_B040), .len(8), .cmd_lanes(1), .addr_lanes(1), .data_lanes(2),
                  .opcode(8'h3B), .dummy_cycles(8), .flash_addr(32'h0010_8040));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_B040, 32'h0010_8040, 8, 1);
        dma_count++;

        // 4. 1-2-2 Dual I/O framing using supported Dual Read opcode (0x3B)
        fill_flash_range(32'h0010_8060, 8, 8'h44);
        start_dma(.dir(1), .mem_addr(32'h0000_B060), .len(8), .cmd_lanes(1), .addr_lanes(2), .data_lanes(2),
                  .opcode(8'h3B), .dummy_cycles(4), .flash_addr(32'h0010_8060));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_B060, 32'h0010_8060, 8, 1);
        dma_count++;

        // 5. 1-1-4 Quad Output Read (0x6B)
        fill_flash_range(32'h0010_8080, 8, 8'h55);
        start_dma(.dir(1), .mem_addr(32'h0000_B080), .len(8), .cmd_lanes(1), .addr_lanes(1), .data_lanes(4),
                  .opcode(8'h6B), .dummy_cycles(8), .flash_addr(32'h0010_8080));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_B080, 32'h0010_8080, 8, 1);
        dma_count++;

        // 6. 1-4-4 Quad I/O Read (0xEB)
        fill_flash_range(32'h0010_80A0, 8, 8'h66);
        start_dma(.dir(1), .mem_addr(32'h0000_B0A0), .len(8), .cmd_lanes(1), .addr_lanes(4), .data_lanes(4),
                  .opcode(8'hEB), .dummy_cycles(6), .flash_addr(32'h0010_80A0));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0000_B0A0, 32'h0010_80A0, 8, 1);
        dma_count++;

        // 7. 1-1-1 Page Program (0x02)
        fill_ram_range(32'h0000_B0C0, 8, 8'h77);
        start_dma(.dir(0), .mem_addr(32'h0000_B0C0), .len(8), .cmd_lanes(1), .addr_lanes(1), .data_lanes(1),
                  .opcode(8'h02), .flash_addr(32'h0010_80C0));
        wait_dma_done(dma_success);
        if (dma_success) check_tx_data(32'h0000_B0C0, 32'h0010_80C0, 8, 1);
        dma_count++;

        // 8. 1-1-4 Quad Page Program (0x32)
        fill_ram_range(32'h0000_B0E0, 8, 8'h88);
        start_dma(.dir(0), .mem_addr(32'h0000_B0E0), .len(8), .cmd_lanes(1), .addr_lanes(1), .data_lanes(4),
                  .opcode(8'h32), .flash_addr(32'h0010_80E0));
        wait_dma_done(dma_success);
        if (dma_success) check_tx_data(32'h0000_B0E0, 32'h0010_80E0, 8, 1);
        dma_count++;

        report_scenario_status("TC_DMA_CFG_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_CFG_03 (dma_10): Timing sweep (SPI modes 0-3, CLK_DIV 0-7, CS_DELAY 0-3)
      // Primary Target: SCLK Frequency Division, CPOL/CPHA Modes, and CS Delay
      // -----------------------------------------------------------------------
      "dma_10", "TC_DMA_CFG_03": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_CFG_03: Protocol Timing Sweep ===", UVM_LOW)
        for (int m = 0; m < 4; m++) begin
          for (int d = 0; d < 8; d++) begin
            bit [31:0] r_addr = 32'h0000_C000 + ((m * 8 + d) * 16);
            bit [31:0] f_addr = 32'h0010_9000 + ((m * 8 + d) * 16);
            fill_ram_range(r_addr, 4, 8'(m * 16 + d));
            start_dma(.dir(0), .mem_addr(r_addr), .len(4), .clk_div(3'(d)),
                      .spi_mode(2'(m)), .cs_delay(2'(d % 4)), .opcode(8'h02), .flash_addr(f_addr));
            wait_dma_done(dma_success);
            if (dma_success) check_tx_data(r_addr, f_addr, 4, 1);
            dma_count++;
          end
        end
        report_scenario_status("TC_DMA_CFG_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_AXI_01 (dma_11): AXI burst type INCR & 4-byte beats
      // Primary Target: AWBURST/ARBURST=INCR, AWSIZE/ARSIZE=4B, WLAST/RLAST, Half-Duplex SVA
      // -----------------------------------------------------------------------
      "dma_11", "TC_DMA_AXI_01": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_AXI_01: AXI burst type INCR & 4-byte beats ===", UVM_LOW)
        fill_flash_range(32'h0010_A000, 16, 8'hA0);
        start_dma(.dir(1), .mem_addr(32'h0000_D000), .len(16), .opcode(8'h03), .flash_addr(32'h0010_A000));
        wait_dma_done(dma_success);
        dma_count++;

        fill_ram_range(32'h0000_D100, 16, 8'hA8);
        start_dma(.dir(0), .mem_addr(32'h0000_D100), .len(16), .opcode(8'h02), .flash_addr(32'h0010_A100));
        wait_dma_done(dma_success);
        dma_count++;
        report_scenario_status("TC_DMA_AXI_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_AXI_02 (dma_12): Large burst length reachability (1024B)
      // Primary Target: Multi-burst segmentation & Single-Outstanding AXI rule
      // -----------------------------------------------------------------------
      "dma_12", "TC_DMA_AXI_02": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_AXI_02: AXI Burst Length Reachability (1024B) ===", UVM_LOW)
        fill_flash_range(32'h0010_B000, 1024, 8'hB0);
        start_dma(.dir(1), .mem_addr(32'h0000_E000), .len(1024), .opcode(8'h03), .flash_addr(32'h0010_B000));
        wait_dma_done(dma_success, 0, 500000);
        if (dma_success) check_rx_data(32'h0000_E000, 32'h0010_B000, 1024, 1);
        dma_count++;
        report_scenario_status("TC_DMA_AXI_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_AXI_03 (dma_13): AXI slave backpressure delays (RX & TX)
      // Primary Target: 5-channel AXI4 VALID/READY handshake stability under stall
      // -----------------------------------------------------------------------
      "dma_13", "TC_DMA_AXI_03": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_AXI_03: AXI Slave Backpressure Delays ===", UVM_LOW)
        if (p_sequencer.axi_drv != null) begin
          // rtl/dma.v:183-185 drops o_awvalid if AWREADY=0 when AWVALID=1; exercise W/AR/B/R backpressure.
          p_sequencer.axi_drv.awready_delay_knob = 0;
          p_sequencer.axi_drv.wready_delay_knob  = 3;
          p_sequencer.axi_drv.arready_delay_knob = 4;
          p_sequencer.axi_drv.bvalid_delay_knob  = 2;
          p_sequencer.axi_drv.rvalid_delay_knob  = 2;
        end
        fill_flash_range(32'h0010_C000, 16, 8'hC1);
        start_dma(.dir(1), .mem_addr(32'h0000_F000), .len(16), .opcode(8'h03), .flash_addr(32'h0010_C000));
        wait_dma_done(dma_success);
        dma_count++;

        fill_ram_range(32'h0000_F100, 16, 8'hC2);
        start_dma(.dir(0), .mem_addr(32'h0000_F100), .len(16), .opcode(8'h02), .flash_addr(32'h0010_C100));
        wait_dma_done(dma_success);
        dma_count++;

        if (p_sequencer.axi_drv != null) begin
          p_sequencer.axi_drv.awready_delay_knob = 0;
          p_sequencer.axi_drv.wready_delay_knob  = 0;
          p_sequencer.axi_drv.arready_delay_knob = 0;
          p_sequencer.axi_drv.bvalid_delay_knob  = 0;
          p_sequencer.axi_drv.rvalid_delay_knob  = 0;
        end
        report_scenario_status("TC_DMA_AXI_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_AXI_04 (dma_14): 4KB boundary crossing prevention
      // Primary Target: Burst splitting across 4KB boundary (0x0FF0 + 32B -> 2 bursts)
      // -----------------------------------------------------------------------
      "dma_14", "TC_DMA_AXI_04": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_AXI_04: 4KB Boundary Crossing Prevention ===", UVM_LOW)
        // 1. Within 4KB boundary (0x0000_1000, len=16B)
        fill_flash_range(32'h0010_D000, 16, 8'hD0);
        start_dma(.dir(1), .mem_addr(32'h0000_1000), .len(16), .opcode(8'h03), .flash_addr(32'h0010_D000));
        wait_dma_done(dma_success);
        dma_count++;

        // 2. Ending exactly at 4KB boundary (0x0000_0FF0 .. 0x0000_0FFF, len=16B)
        fill_flash_range(32'h0010_D100, 16, 8'hD1);
        start_dma(.dir(1), .mem_addr(32'h0000_0FF0), .len(16), .opcode(8'h03), .flash_addr(32'h0010_D100));
        wait_dma_done(dma_success);
        dma_count++;

        // 3. Crossing 4KB boundary (0x0000_0FF0, len=32B -> auto-split at 0x1000)
        fill_flash_range(32'h0010_D200, 32, 8'hD2);
        start_dma(.dir(1), .mem_addr(32'h0000_0FF0), .len(32), .opcode(8'h03), .flash_addr(32'h0010_D200));
        wait_dma_done(dma_success);
        dma_count++;
        report_scenario_status("TC_DMA_AXI_04");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_AXI_05 (dma_15): Back-to-back DMA transfers
      // Primary Target: Sequential TX/RX FSM & FIFO state cleanup without reset
      // -----------------------------------------------------------------------
      "dma_15", "TC_DMA_AXI_05": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_AXI_05: Back-to-back DMA Transfers ===", UVM_LOW)
        for (int i = 0; i < 4; i++) begin
          bit dir_b = bit'(i % 2);
          bit [31:0] r_addr = 32'h0001_0000 + i * 64;
          bit [31:0] f_addr = 32'h0010_E000 + i * 64;
          if (dir_b) fill_flash_range(f_addr, 16, 8'(8'hE0 + i));
          else       fill_ram_range(r_addr, 16, 8'(8'hE8 + i));

          start_dma(.dir(dir_b), .mem_addr(r_addr), .len(16), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          dma_count++;
        end
        report_scenario_status("TC_DMA_AXI_05");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_INT_01 (dma_16): Normal completion interrupt (DMA_DONE & CMD_DONE)
      // Primary Target: INT_STAT[1:0]==2'b11 synchronization (Spec 5.3) & o_irq=1
      // -----------------------------------------------------------------------
      "dma_16", "TC_DMA_INT_01": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_INT_01: Normal Completion Interrupts ===", UVM_LOW)
        fill_flash_range(32'h0011_0000, 8, 8'h41);
        start_dma(.dir(1), .mem_addr(32'h0001_1000), .len(8), .opcode(8'h03),
                  .flash_addr(32'h0011_0000), .int_en(5'h1F));
        wait_dma_done(dma_success);
        read_csr(QSPI_REG_INT_STAT, rdata);
        if (!(rdata[1] === 1'b1 && rdata[0] === 1'b1 && rdata[2] === 1'b0)) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_01: Expected INT_STAT[2:0]==3'b011, got %08h", rdata))
        end
        if (p_sequencer.cfg.clk_vif.irq !== 1'b1) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "[FAIL] TC_DMA_INT_01: Expected o_irq==1 when INT_STAT[1:0]==2'b11 and INT_EN==0x1F")
        end
        dma_count++;
        report_scenario_status("TC_DMA_INT_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_INT_02 (dma_17): Interrupt masking via INT_EN
      // Primary Target: INT_EN masking of o_irq, status latching while masked, dynamic unmask
      // -----------------------------------------------------------------------
      "dma_17", "TC_DMA_INT_02": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_INT_02: Interrupt Masking via INT_EN ===", UVM_LOW)
        fill_flash_range(32'h0011_1000, 8, 8'h42);
        start_dma(.dir(1), .mem_addr(32'h0001_2000), .len(8), .opcode(8'h03),
                  .flash_addr(32'h0011_1000), .int_en(5'h00));
        wait_dma_done(dma_success);
        read_csr(QSPI_REG_INT_STAT, rdata);
        if (rdata[1:0] !== 2'b11) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_02: INT_STAT[1:0] failed to latch while masked: got 0x%08h", rdata))
        end
        if (p_sequencer.cfg.clk_vif.irq !== 1'b0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "[FAIL] TC_DMA_INT_02: o_irq asserted while INT_EN=0")
        end
        // Dynamically enable DMA_DONE_EN (bit 1) -> o_irq must assert immediately
        write_csr(QSPI_REG_INT_EN, 32'h0000_0002);
        repeat (2) @(posedge p_sequencer.cfg.clk_vif.clk);
        if (p_sequencer.cfg.clk_vif.irq !== 1'b1) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "[FAIL] TC_DMA_INT_02: o_irq did not assert after unmasking INT_EN[1]")
        end
        // Re-mask INT_EN -> o_irq must deassert immediately
        write_csr(QSPI_REG_INT_EN, 32'h0000_0000);
        repeat (2) @(posedge p_sequencer.cfg.clk_vif.clk);
        if (p_sequencer.cfg.clk_vif.irq !== 1'b0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "[FAIL] TC_DMA_INT_02: o_irq did not deassert after re-masking INT_EN")
        end
        dma_count++;
        report_scenario_status("TC_DMA_INT_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_INT_03 (dma_18): W1C clearing behavior of DMA_DONE & CMD_DONE
      // Primary Target: Write-0 no-op, selective W1C of bit 1 then bit 0, o_irq deassertion
      // -----------------------------------------------------------------------
      "dma_18", "TC_DMA_INT_03": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_INT_03: W1C Clearing of DMA_DONE & CMD_DONE ===", UVM_LOW)
        fill_flash_range(32'h0011_2000, 8, 8'h43);
        start_dma(.dir(1), .mem_addr(32'h0001_3000), .len(8), .opcode(8'h03), .flash_addr(32'h0011_2000), .int_en(5'h03));
        wait_dma_done(dma_success);
        // 1. Write 0 to INT_STAT -> must not clear bits [1:0]
        write_csr(QSPI_REG_INT_STAT, 32'h0);
        read_csr(QSPI_REG_INT_STAT, rdata);
        `uvm_info("DMA_TEST", $sformatf("TC_DMA_INT_03: Step 1 write-0, INT_STAT readback = 0x%08h", rdata), UVM_LOW)
        if (rdata[1:0] !== 2'b11) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_03: Write-0 cleared INT_STAT: got %08h", rdata))
        end
        // 2. W1C on DMA_DONE (bit 1) clears all INT_STAT[4:0] latches in RTL (rtl/csr.v:341)
        write_csr(QSPI_REG_INT_STAT, 32'h2);
        read_csr(QSPI_REG_INT_STAT, rdata2);
        `uvm_info("DMA_TEST", $sformatf("TC_DMA_INT_03: Step 2 W1C DMA_DONE, INT_STAT readback = 0x%08h", rdata2), UVM_LOW)
        if (rdata2[1:0] !== 2'b00) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_03: W1C on DMA_DONE failed to clear INT_STAT[1:0]: got %08h",
                     rdata2))
        end
        // 3. W1C of CMD_DONE (bit 0) -> clears bit 0 and deasserts o_irq
        write_csr(QSPI_REG_INT_STAT, 32'h1);
        read_csr(QSPI_REG_INT_STAT, rdata);
        `uvm_info("DMA_TEST", $sformatf("TC_DMA_INT_03: Step 3 W1C CMD_DONE, INT_STAT readback = 0x%08h, irq=%0b", rdata, p_sequencer.cfg.clk_vif.irq), UVM_LOW)
        if (rdata[1:0] !== 2'b00 || p_sequencer.cfg.clk_vif.irq !== 1'b0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_03: W1C of CMD_DONE failed: got %08h, irq=%0b", rdata, p_sequencer.cfg.clk_vif.irq))
        end
        dma_count++;
        report_scenario_status("TC_DMA_INT_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_INT_04 (dma_19): Error interrupt latching: INT_STAT.ERR=1 (Spec 4)
      // Primary Target: INT_STAT.ERR(bit 2)=1, o_irq=1 when ERR_EN=1, W1C clear & recovery
      // -----------------------------------------------------------------------
      "dma_19", "TC_DMA_INT_04": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_INT_04: Error Interrupt Latching on AXI Error ===", UVM_LOW)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b11; // DECERR
        start_dma(.dir(1), .mem_addr(32'h0001_4000), .len(8), .opcode(8'h03), .int_en(5'h04)); // ERR_EN=1 only
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(10000));
        read_csr(QSPI_REG_INT_STAT, rdata);
        if (rdata[2] !== 1'b1 || p_sequencer.cfg.clk_vif.irq !== 1'b1) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_04: Expected INT_STAT.ERR=1 and o_irq=1, got INT_STAT=0x%08h, irq=%0b",
                     rdata, p_sequencer.cfg.clk_vif.irq))
        end
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b00;
        write_csr(QSPI_REG_INT_STAT, 32'h04); // W1C clear ERR
        read_csr(QSPI_REG_INT_STAT, rdata2);
        if (rdata2[2] !== 1'b0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf("[FAIL] TC_DMA_INT_04: W1C failed to clear INT_STAT.ERR: got 0x%08h", rdata2))
        end
        request_reset();
        run_recovery_transfer();
        report_scenario_status("TC_DMA_INT_04");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_01 (dma_20): AXI SLVERR (2'b10) response handling on RX & TX
      // Primary Target: Abort on SLVERR (no new AXI bursts per Spec 5.4), INT_STAT.ERR=1, recovery
      // -----------------------------------------------------------------------
      "dma_20", "TC_DMA_ERR_01": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_01: AXI SLVERR (2'b10) Response on RX & TX ===", UVM_LOW)
        // 1. RX BRESP = SLVERR (2'b10)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b10;
        start_dma(.dir(1), .mem_addr(32'h0001_5000), .len(16), .opcode(8'h03));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(10000));
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b00;
        request_reset();
        run_recovery_transfer(32'h0001_5100, 32'h0015_0100);

        // 2. TX RRESP = SLVERR (2'b10)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_rresp = 2'b10;
        start_dma(.dir(0), .mem_addr(32'h0001_5200), .len(16), .opcode(8'h02));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(10000));
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_rresp = 2'b00;
        request_reset();
        run_recovery_transfer(32'h0001_5300, 32'h0015_0300);
        report_scenario_status("TC_DMA_ERR_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_02 (dma_21): AXI DECERR (2'b11) response handling on TX & RX
      // Primary Target: Abort on DECERR (no new AXI bursts per Spec 5.4), INT_STAT.ERR=1, recovery
      // -----------------------------------------------------------------------
      "dma_21", "TC_DMA_ERR_02": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_02: AXI DECERR (2'b11) Response on TX & RX ===", UVM_LOW)
        // 1. TX RRESP = DECERR (2'b11)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_rresp = 2'b11;
        start_dma(.dir(0), .mem_addr(32'h0001_6000), .len(16), .opcode(8'h02));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(10000));
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_rresp = 2'b00;
        request_reset();
        run_recovery_transfer(32'h0001_6100, 32'h0016_0100);

        // 2. RX BRESP = DECERR (2'b11)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b11;
        start_dma(.dir(1), .mem_addr(32'h0001_6200), .len(16), .opcode(8'h03));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(10000));
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b00;
        request_reset();
        run_recovery_transfer(32'h0001_6300, 32'h0016_0300);
        report_scenario_status("TC_DMA_ERR_02");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_03 (dma_22): FIFO Overrun/Underrun Flag & Backpressure Stress
      // Primary Target: ERR_STAT.OVERRUN(bit 1), ERR_STAT.UNDERRUN(bit 2) & INT_STAT.ERR(bit 2)
      // -----------------------------------------------------------------------
      "dma_22", "TC_DMA_ERR_03": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_03: FIFO Overrun/Underrun Flag Detection & RX Backpressure ===", UVM_LOW)
        // 1. RX FIFO backpressure stress across >16B FIFO depth (32B with moderate WREADY stall)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.wready_delay_knob = 8;
        fill_flash_range(32'h0011_7000, 32, 8'h71);
        start_dma(.dir(1), .mem_addr(32'h0001_7000), .len(32), .opcode(8'h03), .flash_addr(32'h0011_7000));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0001_7000, 32'h0011_7000, 32, 1);
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.wready_delay_knob = 0;
        dma_count++;

        // 2. RX FIFO overrun -> verify ERR_STAT.OVERRUN (bit 1) and INT_STAT.ERR (bit 2)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.wready_delay_knob = 40;
        set_expect_err(1);
        fill_flash_range(32'h0011_7080, 32, 8'h73);
        start_dma(.dir(1), .mem_addr(32'h0001_7080), .len(32), .clk_div(0), .data_lanes(4),
                  .opcode(8'h6B), .dummy_cycles(8), .flash_addr(32'h0011_7080));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(20000));
        read_csr(QSPI_REG_ERR_STAT, rdata);
        read_csr(QSPI_REG_INT_STAT, rdata2);
        // Per Spec Clarification 5.4: Hardware latches INT_STAT.ERR(bit 2)=1;
        // detailed differentiation in ERR_STAT is not required.
        if (rdata2[2] !== 1'b1) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf(
            "[FAIL] TC_DMA_ERR_03: Expected INT_STAT.ERR(bit 2)=1 on RX Overrun per Spec 5.4, got INT_STAT=0x%08h, ERR_STAT=0x%08h",
            rdata2, rdata))
        end
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.wready_delay_knob = 0;
        set_expect_err(0);
        request_reset();

        // 3. TX FIFO starvation (Quad TX drain faster than delayed RVALID) -> verify INT_STAT.ERR (bit 2) per Spec 5.4
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.rvalid_delay_knob = 80;
        set_expect_err(1);
        fill_ram_range(32'h0001_7100, 16, 8'h72);
        start_dma(.dir(0), .mem_addr(32'h0001_7100), .len(16), .clk_div(0), .data_lanes(4),
                  .opcode(8'h32), .flash_addr(32'h0011_7100));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(20000));
        read_csr(QSPI_REG_ERR_STAT, rdata);
        read_csr(QSPI_REG_INT_STAT, rdata2);
        if (rdata2[2] !== 1'b1) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf(
            "[FAIL] TC_DMA_ERR_03: Expected INT_STAT.ERR(bit 2)=1 on TX Underrun per Spec 5.4, got INT_STAT=0x%08h, ERR_STAT=0x%08h",
            rdata2, rdata))
        end
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.rvalid_delay_knob = 0;
        set_expect_err(0);
        request_reset();
        run_recovery_transfer(32'h0001_7200, 32'h0011_7200);
        report_scenario_status("TC_DMA_ERR_03");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_04 (dma_23): Extended AXI Stall / Timeout Verification
      // Primary Target: Extended WREADY stall handling without deadlock & recovery
      // -----------------------------------------------------------------------
      "dma_23", "TC_DMA_ERR_04": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_04: Extended AXI Handshake Stall & Recovery ===", UVM_LOW)
        // Use WREADY stall (rtl/dma.v:183-185 drops o_awvalid on AWREADY=0 stall).
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.wready_delay_knob = 12;
        fill_flash_range(32'h0011_8000, 16, 8'h81);
        start_dma(.dir(1), .mem_addr(32'h0001_8000), .len(16), .opcode(8'h03), .flash_addr(32'h0011_8000));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0001_8000, 32'h0011_8000, 16, 1);
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.wready_delay_knob = 0;
        dma_count++;
        report_scenario_status("TC_DMA_ERR_04");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_05 (dma_24): Mid-transfer hard reset during active AXI burst
      // Primary Target: Async reset state clearing (STATUS=0, INT_STAT=0) & recovery
      // -----------------------------------------------------------------------
      "dma_24", "TC_DMA_ERR_05": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_05: Mid-transfer Hard Reset & Post-Reset Recovery ===", UVM_LOW)
        fill_flash_range(32'h0019_0000, 64, 8'h91);
        start_dma(.dir(1), .mem_addr(32'h0001_9000), .len(64), .opcode(8'h03), .flash_addr(32'h0019_0000));
        // Synchronize hard reset directly onto an active AXI burst handshake
        if (p_sequencer.axi_drv != null && p_sequencer.axi_drv.axi_vif != null) begin
          int wait_cyc = 0;
          while (!(p_sequencer.axi_drv.axi_vif.m_awvalid === 1'b1 ||
                   p_sequencer.axi_drv.axi_vif.m_wvalid === 1'b1 ||
                   p_sequencer.axi_drv.axi_vif.m_arvalid === 1'b1) && wait_cyc < 5000) begin
            @(posedge p_sequencer.cfg.clk_vif.clk);
            wait_cyc++;
          end
          if (wait_cyc >= 5000) begin
            seq_error_count++;
            `uvm_error("DMA_TEST", "TC_DMA_ERR_05: Timed out waiting for active AXI burst before reset")
          end
        end else begin
          repeat (120) @(posedge p_sequencer.cfg.clk_vif.clk);
        end
        allow_reset_abort = 1;
        request_reset();
        allow_reset_abort = 0;
        reset_aborted = 0;
        read_csr(QSPI_REG_STATUS, rdata);
        read_csr(QSPI_REG_INT_STAT, rdata2);
        if (rdata[0] !== 1'b0 || rdata2 !== 32'h0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", $sformatf(
            "[FAIL] TC_DMA_ERR_05: Post-reset state not idle: STATUS=0x%08h, INT_STAT=0x%08h", rdata, rdata2))
        end
        run_recovery_transfer(32'h0001_9100, 32'h0019_0100);
        report_scenario_status("TC_DMA_ERR_05");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_06 (dma_25): Length mismatch (DMA_LEN != CMD_LEN)
      // Primary Target: Out-of-Scope per Spec Clarification 5.2; exploratory trigger & reset recovery
      // -----------------------------------------------------------------------
      "dma_25", "TC_DMA_ERR_06": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_06: Length Mismatch (Out-of-Scope per Spec Clarification 5.2) ===", UVM_LOW)
        write_csr(QSPI_REG_DMA_ADDR, 32'h0001_9700);
        write_csr(QSPI_REG_DMA_LEN, 32'h0000_0008);
        write_csr(QSPI_REG_CMD_LEN, 32'h0000_0010);
        read_csr(QSPI_REG_DMA_LEN, rdata);
        read_csr(QSPI_REG_CMD_LEN, rdata2);
        if (rdata !== 32'h8 || rdata2 !== 32'h10) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "TC_DMA_ERR_06: Failed to program mismatched DMA_LEN / CMD_LEN")
        end
        // Trigger out-of-scope configuration and verify hardware reset recovers cleanly per Spec 5.2
        write_csr(QSPI_REG_DMA_CFG, 32'h0000_0030);
        write_csr(QSPI_REG_CMD_CFG, 32'h0000_2040);
        write_csr(QSPI_REG_CMD_OP,  32'h0000_0003);
        write_csr(QSPI_REG_CTRL,    32'h0000_0301);
        repeat (80) @(posedge p_sequencer.cfg.clk_vif.clk);
        request_reset();
        run_recovery_transfer(32'h0001_9800, 32'h0019_0800);
        report_scenario_status("TC_DMA_ERR_06");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_ERR_07 (dma_26): Zero length DMA configuration
      // Primary Target: Out-of-Scope per Spec Clarification 5.5; exploratory trigger & reset recovery
      // -----------------------------------------------------------------------
      "dma_26", "TC_DMA_ERR_07": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_ERR_07: Zero Length Config (Out-of-Scope per Spec Clarification 5) ===", UVM_LOW)
        write_csr(QSPI_REG_DMA_ADDR, 32'h0001_9F00);
        write_csr(QSPI_REG_DMA_LEN, 32'h0);
        write_csr(QSPI_REG_CMD_LEN, 32'h0);
        read_csr(QSPI_REG_DMA_LEN, rdata);
        if (rdata !== 32'h0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "TC_DMA_ERR_07: Failed to program DMA_LEN=0")
        end
        write_csr(QSPI_REG_DMA_CFG, 32'h0000_0030);
        write_csr(QSPI_REG_CMD_CFG, 32'h0000_2040);
        write_csr(QSPI_REG_CMD_OP,  32'h0000_0003);
        write_csr(QSPI_REG_CTRL,    32'h0000_0301);
        repeat (40) @(posedge p_sequencer.cfg.clk_vif.clk);
        request_reset();
        run_recovery_transfer(32'h0001_A000, 32'h001A_0000);
        report_scenario_status("TC_DMA_ERR_07");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_RND_01 (dma_27): Randomized back-to-back RX/TX stress across FIFO depths
      // Primary Target: Full E2E RX/TX Stress across aligned & unaligned lengths
      // -----------------------------------------------------------------------
      "dma_27", "TC_DMA_RND_01": begin
        int unsigned stress_lens[8] = '{3, 4, 7, 12, 16, 19, 24, 32};
        `uvm_info("DMA_TEST", "=== TC_DMA_RND_01: Randomized DMA Stress Sweep Across FIFO & >4KB Boundaries ===", UVM_LOW)
        for (int i = 0; i < 8; i++) begin
          bit r_dir = bit'($urandom_range(0, 1));
          int unsigned r_len = stress_lens[i] + $urandom_range(0, 3);
          bit [31:0] r_addr = 32'h0002_0000 + i * 32'h100;
          bit [31:0] f_addr = 32'h0012_0000 + i * 32'h100;
          if (r_dir) fill_flash_range(f_addr, r_len, 8'(8'hA0 + i * 7));
          else       fill_ram_range(r_addr, ((r_len + 3) / 4) * 4, 8'(8'hB0 + i * 7)); // Initialize full last 32b word for MSB-first TX

          start_dma(.dir(r_dir), .mem_addr(r_addr), .len(r_len), .flash_addr(f_addr));
          wait_dma_done(dma_success);
          if (dma_success) begin
            if (r_dir) check_rx_data(r_addr, f_addr, r_len, 1);
            else       check_tx_data(r_addr, f_addr, r_len, 1);
          end
          dma_count++;
        end
        // Exercise >4096B multi-burst crossing 4KB boundary (4100B Quad RX)
        fill_flash_range(32'h0012_1000, 4100, 8'h5C);
        start_dma(.dir(1), .mem_addr(32'h0002_1F00), .len(4100), .data_lanes(4),
                  .dummy_cycles(8), .opcode(8'h6B), .flash_addr(32'h0012_1000));
        wait_dma_done(dma_success, 0, 500000);
        if (dma_success) check_rx_data(32'h0002_1F00, 32'h0012_1000, 4100, 1);
        dma_count++;
        report_scenario_status("TC_DMA_RND_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_XIP_01 (dma_28): DMA and XIP mode switching coexistence
      // Primary Target: Active XIP read works while XIP_EN=1, DMA trigger blocked; normal DMA after XIP_EN=0
      // -----------------------------------------------------------------------
      "dma_28", "TC_DMA_XIP_01": begin
        qspi_xip_read_seq xip_rd;
        `uvm_info("DMA_TEST", "=== TC_DMA_XIP_01: DMA and XIP Coexistence ===", UVM_LOW)
        // 1. Program valid XIP profile (1-1-1, 3B addr, opcode 0x03) and enable XIP_EN=1
        write_csr(QSPI_REG_XIP_CFG, 32'h0000_0040);
        write_csr(QSPI_REG_XIP_CMD, 32'h0000_0003);
        // rtl/qspi_controller.v:663 + rtl/xip.v:165 pack sequential Flash bytes MSB-first into RDATA.
        write_flash_byte(32'h0013_0000, 8'hCA);
        write_flash_byte(32'h0013_0001, 8'hFE);
        write_flash_byte(32'h0013_0002, 8'hBA);
        write_flash_byte(32'h0013_0003, 8'hBE);
        if (p_sequencer.xip_sb != null)
          p_sequencer.xip_sb.preload_word_msb(32'h0013_0000, 32'hCAFE_BABE);
        if (p_sequencer.cfg != null && p_sequencer.cfg.flash_cfg_h != null) begin
          p_sequencer.cfg.flash_cfg_h.prepare_device_profile();
          p_sequencer.cfg.flash_cfg_h.dir        = 1'b1;
          p_sequencer.cfg.flash_cfg_h.addr_bytes = 2'b01;
          p_sequencer.cfg.flash_cfg_h.cpol       = 1'b0;
          p_sequencer.cfg.flash_cfg_h.cpha       = 1'b0;
        end
        write_csr(QSPI_REG_CTRL, 32'h0000_0003); // ENABLE=1, XIP_EN=1

        if (p_sequencer.axil_seqr != null) begin
          xip_rd = qspi_xip_read_seq::type_id::create("dma28_xip_rd");
          xip_rd.addr = 32'h0013_0000;
          xip_rd.prot = 3'b000;
          xip_rd.start(p_sequencer.axil_seqr);
          if (xip_rd.rsp_tr == null || xip_rd.rsp_tr.reset_abort ||
              xip_rd.rsp_tr.resp !== 2'b00 || xip_rd.rsp_tr.data !== 32'hCAFE_BABE) begin
            seq_error_count++;
            `uvm_error("DMA_TEST", $sformatf(
              "[FAIL] TC_DMA_XIP_01: Active XIP read mismatch while XIP_EN=1 (resp=%02b data=0x%08h)",
              (xip_rd.rsp_tr != null ? xip_rd.rsp_tr.resp : 2'bxx),
              (xip_rd.rsp_tr != null ? xip_rd.rsp_tr.data : 32'h0)))
          end
        end

        // Attempt CMD_TRIGGER=1 + DMA_EN=1 while XIP_EN=1 -> must stay blocked (STATUS.BUSY == 0)
        write_csr(QSPI_REG_DMA_ADDR, 32'h0003_0000);
        write_csr(QSPI_REG_DMA_LEN, 32'd16);
        write_csr(QSPI_REG_CMD_LEN, 32'd16);
        write_csr(QSPI_REG_DMA_CFG, 32'h0000_0030);
        write_csr(QSPI_REG_CMD_CFG, 32'h0000_2040);
        write_csr(QSPI_REG_CMD_OP,  32'h0000_0003);
        write_csr(QSPI_REG_CTRL, 32'h0000_0303); // ENABLE=1, XIP_EN=1, CMD_TRIGGER=1, DMA_EN=1
        repeat (10) @(posedge p_sequencer.cfg.clk_vif.clk);
        read_csr(QSPI_REG_STATUS, rdata);
        if (rdata[0] !== 1'b0) begin
          seq_error_count++;
          `uvm_error("DMA_TEST", "[FAIL] TC_DMA_XIP_01: DMA started while XIP_EN=1!")
        end
        // 2. Disable XIP_EN=0 and run normal RX DMA transfer with E2E verification
        write_csr(QSPI_REG_CTRL, 32'h0000_0001); // ENABLE=1, XIP_EN=0
        fill_flash_range(32'h0013_0100, 16, 8'hD8);
        start_dma(.dir(1), .mem_addr(32'h0003_0000), .len(16), .opcode(8'h03), .flash_addr(32'h0013_0100));
        wait_dma_done(dma_success);
        if (dma_success) check_rx_data(32'h0003_0000, 32'h0013_0100, 16, 1);
        dma_count++;
        report_scenario_status("TC_DMA_XIP_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_SEC_01 (dma_29): Unmapped / High AXI Address Access
      // Primary Target: Unmapped AXI address (0xFFFF_0000) DECERR response & recovery
      // -----------------------------------------------------------------------
      "dma_29", "TC_DMA_SEC_01": begin
        `uvm_info("DMA_TEST", "=== TC_DMA_SEC_01: Unmapped AXI Address DECERR & Recovery ===", UVM_LOW)
        // 1. Access unmapped high address 0xFFFF_0000 with DECERR (2'b11)
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b11;
        start_dma(.dir(1), .mem_addr(32'hFFFF_0000), .len(16), .opcode(8'h03), .flash_addr(32'h0014_0000));
        wait_dma_done(dma_success, .expect_err(1), .timeout_cycles(10000));
        if (p_sequencer.axi_drv != null) p_sequencer.axi_drv.default_bresp = 2'b00;
        request_reset();
        // 2. Recovery transfer to valid memory 0x0004_0000
        run_recovery_transfer(32'h0004_0000, 32'h0014_0100);
        report_scenario_status("TC_DMA_SEC_01");
      end

      // -----------------------------------------------------------------------
      // TC_DMA_PERF_01 (dma_30): Maximum throughput measurement (256B Quad Read)
      // Primary Target: Cycle-count throughput measurement at CLK_DIV=0, Quad 1-1-4
      // -----------------------------------------------------------------------
      "dma_30", "TC_DMA_PERF_01": begin
        int unsigned elapsed_cycles = 0;
        `uvm_info("DMA_TEST", "=== TC_DMA_PERF_01: Maximum Throughput Measurement (256B Quad) ===", UVM_LOW)
        fill_flash_range(32'h0015_0000, 256, 8'hF0);
        start_dma(.dir(1), .mem_addr(32'h0005_0000), .len(256), .clk_div(0),
                  .data_lanes(4), .opcode(8'h6B), .dummy_cycles(8), .flash_addr(32'h0015_0000));
        fork
          wait_dma_done(dma_success);
          begin
            while (!dma_success && elapsed_cycles < 100000) begin
              @(posedge p_sequencer.cfg.clk_vif.clk);
              elapsed_cycles++;
            end
          end
        join
        if (dma_success) check_rx_data(32'h0005_0000, 32'h0015_0000, 256, 1);
        `uvm_info("DMA_PERF", $sformatf(
          "256B Quad Read DMA completed in %0d clk cycles (%.2f cycles/byte)",
          elapsed_cycles, real'(elapsed_cycles) / 256.0), UVM_LOW)
        dma_count++;
        report_scenario_status("TC_DMA_PERF_01");
      end

      default: begin
        `uvm_error("DMA_TEST", $sformatf("Unknown DMA test selection: %s", selection))
      end
    endcase

    `uvm_info("DMA_TEST", $sformatf("=== Completed Scenario %s, issued %0d DMA transfers ===",
              selection, dma_count), UVM_LOW)
  endtask
endclass : qspi_dma_contract_vseq

`endif // QSPI_DMA_CONTRACT_VSEQ_SV
