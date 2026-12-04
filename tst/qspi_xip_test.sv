`ifndef QSPI_XIP_TEST_SV
`define QSPI_XIP_TEST_SV

class qspi_xip_test extends qspi_base_test;
  `uvm_component_utils(qspi_xip_test)

  string xip_case = "smoke";
  string canon_case = "XIP_TC_001";
  qspi_xip_contract_vseq vseq_h;

  function new(string name = "qspi_xip_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    uvm_cmdline_processor cli;
    string values[$];
    cli = uvm_cmdline_processor::get_inst();
    if (cli.get_arg_values("+QSPI_XIP_CASE=", values) > 1)
      `uvm_fatal("QSPI_XIP_PLUSARG", "Duplicate +QSPI_XIP_CASE argument")
    if (values.size() == 1) begin
      if (values[0].len() == 0)
        `uvm_fatal("QSPI_XIP_PLUSARG", "Empty +QSPI_XIP_CASE argument")
      xip_case = values[0];
    end
    canon_case = qspi_xip_contract_vseq::canonical_xip_case(xip_case);
    values.delete();
    if (cli.get_arg_values("+QSPI_XIP_RDATA_ORDER=", values) > 0) begin
      case (values[0].toupper())
        "LE": cfg.xip_rdata_le = 1'b1;
        "BE": cfg.xip_rdata_le = 1'b0;
        default: `uvm_fatal("QSPI_XIP_PLUSARG", "+QSPI_XIP_RDATA_ORDER must be LE or BE")
      endcase
    end
  endfunction

  virtual function void build_phase(uvm_phase phase);
    int unsigned min_timeout;
    super.build_phase(phase);
    select_case();

    cfg.enable_axil_agent   = 1;
    cfg.enable_xip_sb       = 1;
    cfg.enable_xip_cov      = 1;
    cfg.enable_flash_agent  = 1;
    cfg.enable_apb_sb       = 1;
    cfg.enable_flow_sb      = 1;
    cfg.enable_status_chk   = 1;
    cfg.enable_sclk_chk     = 1;
    cfg.enable_apb_contract = 1;
    cfg.enable_apb_cov      = 1;
    cfg.enable_flow_cov     = 1;
    cfg.enable_reg_cov      = 1;
    cfg.enable_irq_cov      = 1;

    if (canon_case == "XIP_TC_034") begin
      cfg.enable_dma_agent   = 1;
      cfg.enable_dma_sb      = 1;
      cfg.enable_dma_cov     = 1;
    end

    if (canon_case == "XIP_TC_036")
      min_timeout = 20_000_000;
    else if (canon_case == "XIP_TC_023" || canon_case == "XIP_TC_031" ||
             canon_case == "XIP_TC_032" || canon_case == "XIP_TC_034")
      min_timeout = 2_000_000;
    else
      min_timeout = 1_000_000;

    if (cfg.timeout_cycles < min_timeout)
      cfg.timeout_cycles = min_timeout;
    if (cfg.transaction_timeout_cycles < 400_000)
      cfg.transaction_timeout_cycles = 400_000;
  endfunction

  virtual task run_phase(uvm_phase phase);
    phase.raise_objection(this, "Running qspi_xip_test");
    wait (cfg.clk_vif.rst_n === 1'b1);
    repeat (2) @(posedge cfg.clk_vif.clk);

    vseq_h = qspi_xip_contract_vseq::type_id::create("vseq_h");
    vseq_h.xip_case = canon_case;
    vseq_h.start(env.virtual_seqr);

    repeat (4) @(posedge cfg.clk_vif.clk);
    phase.drop_objection(this, "Completed qspi_xip_test");
  endtask

  virtual function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (!cfg.enable_xip_sb)
      return;
    if (env == null || env.xip_sb == null) begin
      `uvm_fatal("XIP_TEST_CHK", "Missing env or env.xip_sb handle in qspi_xip_test::check_phase")
      return;
    end

    if (canon_case == "XIP_TC_001") begin
      if (env.xip_sb.total_ar_accepted != 1)
        `uvm_error("XIP_TC001_AR_CNT", $sformatf(
          "XIP_TC_001 expected exactly 1 accepted AR request, observed %0d", env.xip_sb.total_ar_accepted))
      if (env.xip_sb.total_r_completed != 1)
        `uvm_error("XIP_TC001_R_CNT", $sformatf(
          "XIP_TC_001 expected 1 completed R response, observed %0d", env.xip_sb.total_r_completed))
      if (env.xip_sb.total_r_matched != 1)
        `uvm_error("XIP_TC001_R_MATCH", $sformatf(
          "XIP_TC_001 expected 1 matched R response, observed %0d", env.xip_sb.total_r_matched))
      if (env.xip_sb.total_spi_matched != 1)
        `uvm_error("XIP_TC001_SPI_CNT", $sformatf(
          "XIP_TC_001 expected 1 matched SPI frame, observed %0d", env.xip_sb.total_spi_matched))
      if (env.xip_sb.total_reset_aborts != 0)
        `uvm_error("XIP_TC001_ABORTS", $sformatf(
          "XIP_TC_001 expected 0 reset aborts, observed %0d", env.xip_sb.total_reset_aborts))
      if (env.xip_sb.max_outstanding_observed != 1)
        `uvm_error("XIP_TC001_CAPACITY", $sformatf(
          "XIP_TC_001 expected max_outstanding_observed=1, observed %0d", env.xip_sb.max_outstanding_observed))
      if (env.xip_sb.in_flight_ar_q.size() != 0 || env.xip_sb.pending_spi_q.size() != 0)
        `uvm_error("XIP_TC001_DRAIN", $sformatf(
          "XIP_TC_001 expected drained XIP SB queues, observed in_flight_ar=%0d pending_spi=%0d",
          env.xip_sb.in_flight_ar_q.size(), env.xip_sb.pending_spi_q.size()))
      if (cfg.enable_xip_cov) begin
        if (env.xip_cov == null) begin
          `uvm_error("XIP_TC001_COV_NULL", "enable_xip_cov=1 but env.xip_cov is null")
        end else begin
          env.xip_cov.drain_batches();
          if (env.xip_cov.ar_sampled != 1 || env.xip_cov.r_sampled != 1 ||
              env.xip_cov.spi_sampled != 1 || env.xip_cov.abort_sampled != 0 ||
              env.xip_cov.pending_xip_spi_frames != 0) begin
            `uvm_error("XIP_TC001_COV_CNT", $sformatf(
              "XIP_TC_001 coverage count mismatch: ar=%0d r=%0d spi=%0d abort=%0d pending_spi=%0d (expected 1/1/1/0/0)",
              env.xip_cov.ar_sampled, env.xip_cov.r_sampled, env.xip_cov.spi_sampled,
              env.xip_cov.abort_sampled, env.xip_cov.pending_xip_spi_frames))
          end
        end
      end
    end else begin
      if (env.xip_sb.in_flight_ar_q.size() != 0 || env.xip_sb.pending_spi_q.size() != 0)
        `uvm_error("XIP_TEST_DRAIN", $sformatf(
          "%s expected drained XIP SB queues, observed in_flight_ar=%0d pending_spi=%0d",
          canon_case, env.xip_sb.in_flight_ar_q.size(), env.xip_sb.pending_spi_q.size()))
      if (env.xip_sb.total_ar_accepted !=
          (env.xip_sb.total_r_completed + env.xip_sb.total_reset_aborts))
        `uvm_error("XIP_TEST_CONSERVATION", $sformatf(
          "%s conservation mismatch: ar=%0d r_done=%0d aborts=%0d",
          canon_case, env.xip_sb.total_ar_accepted,
          env.xip_sb.total_r_completed, env.xip_sb.total_reset_aborts))
      if (env.xip_sb.total_r_mismatches != 0 ||
          env.xip_sb.total_spi_mismatches != 0 ||
          env.xip_sb.isolation_violations != 0)
        `uvm_error("XIP_TEST_MISMATCH", $sformatf(
          "%s scoreboard errors: r_err=%0d spi_err=%0d isol_err=%0d",
          canon_case, env.xip_sb.total_r_mismatches,
          env.xip_sb.total_spi_mismatches, env.xip_sb.isolation_violations))
      if (cfg.enable_xip_cov && env.xip_cov != null)
        env.xip_cov.drain_batches();
      if (canon_case == "XIP_TC_036") begin
        if (!cfg.enable_xip_cov || env.xip_cov == null) begin
          `uvm_error("XIP_TC036_COV_NULL", "XIP_TC_036 requires active xip_cov for functional coverage closure")
        end else if (env.xip_cov.cg_xip_config.get_inst_coverage() < 99.9) begin
          `uvm_error("XIP_TC036_COV_INCOMPLETE", $sformatf(
            "XIP_TC_036 failed cg_xip_config functional coverage closure: %.2f%% (expected 100%% including cp_lane_profile and cx_profile_addr_bytes)",
            env.xip_cov.cg_xip_config.get_inst_coverage()))
        end
      end
    end
  endfunction

  virtual function void report_phase(uvm_phase phase);
    uvm_report_server srv;
    int unsigned total_uvm_errs, total_uvm_fatals;
    bit common_ok;
    bit tc001_ok;
    super.report_phase(phase);
    srv = uvm_report_server::get_server();
    total_uvm_errs   = (srv != null) ? srv.get_severity_count(UVM_ERROR) : 999;
    total_uvm_fatals = (srv != null) ? srv.get_severity_count(UVM_FATAL) : 999;

    common_ok = (env != null && env.xip_sb != null &&
                 total_uvm_errs == 0 && total_uvm_fatals == 0 &&
                 env.xip_sb.in_flight_ar_q.size() == 0 &&
                 env.xip_sb.pending_spi_q.size() == 0 &&
                 env.xip_sb.total_r_mismatches == 0 &&
                 env.xip_sb.total_spi_mismatches == 0 &&
                 env.xip_sb.isolation_violations == 0 &&
                 env.xip_sb.total_ar_accepted ==
                   (env.xip_sb.total_r_completed + env.xip_sb.total_reset_aborts) &&
                 (vseq_h != null && vseq_h.seq_error_count == 0));

    if (canon_case == "XIP_TC_001") begin
      tc001_ok = (common_ok &&
                  env.xip_sb.total_ar_accepted == 1 &&
                  env.xip_sb.total_r_completed == 1 &&
                  env.xip_sb.total_r_matched == 1 &&
                  env.xip_sb.total_spi_matched == 1 &&
                  env.xip_sb.total_reset_aborts == 0 &&
                  env.xip_sb.max_outstanding_observed == 1);
      if (tc001_ok) begin
        `uvm_info("XIP_TEST_VERDICT", $sformatf(
          "[PASS] case=%s (%s) verified: AR=1 R_ok=1 SPI_ok=1 R_err=0 SPI_err=0 IsolErr=0 UVM_ERR=0",
          xip_case, canon_case), UVM_LOW)
      end else begin
        `uvm_info("XIP_TEST_VERDICT", $sformatf(
          "[FAIL] case=%s (%s) failed sign-off: AR=%0d R_ok=%0d SPI_ok=%0d R_err=%0d SPI_err=%0d IsolErr=%0d SeqErr=%0d UVM_ERR=%0d UVM_FATAL=%0d",
          xip_case, canon_case,
          (env != null && env.xip_sb != null ? env.xip_sb.total_ar_accepted : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_r_matched : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_spi_matched : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_r_mismatches : 999),
          (env != null && env.xip_sb != null ? env.xip_sb.total_spi_mismatches : 999),
          (env != null && env.xip_sb != null ? env.xip_sb.isolation_violations : 999),
          (vseq_h != null ? vseq_h.seq_error_count : 999),
          total_uvm_errs, total_uvm_fatals), UVM_LOW)
      end
    end else begin
      if (common_ok) begin
        `uvm_info("XIP_TEST_VERDICT", $sformatf(
          "[PASS] case=%s (%s) verified: AR=%0d R_ok=%0d SPI_ok=%0d Aborts=%0d R_err=0 SPI_err=0 IsolErr=0 UVM_ERR=0",
          xip_case, canon_case, env.xip_sb.total_ar_accepted,
          env.xip_sb.total_r_matched, env.xip_sb.total_spi_matched,
          env.xip_sb.total_reset_aborts), UVM_LOW)
      end else begin
        `uvm_info("XIP_TEST_VERDICT", $sformatf(
          "[FAIL] case=%s (%s) failed sign-off: AR=%0d R_done=%0d R_ok=%0d SPI_ok=%0d Aborts=%0d R_err=%0d SPI_err=%0d IsolErr=%0d SeqErr=%0d UVM_ERR=%0d UVM_FATAL=%0d",
          xip_case, canon_case,
          (env != null && env.xip_sb != null ? env.xip_sb.total_ar_accepted : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_r_completed : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_r_matched : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_spi_matched : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_reset_aborts : 0),
          (env != null && env.xip_sb != null ? env.xip_sb.total_r_mismatches : 999),
          (env != null && env.xip_sb != null ? env.xip_sb.total_spi_mismatches : 999),
          (env != null && env.xip_sb != null ? env.xip_sb.isolation_violations : 999),
          (vseq_h != null ? vseq_h.seq_error_count : 999),
          total_uvm_errs, total_uvm_fatals), UVM_LOW)
      end
    end
  endfunction

endclass : qspi_xip_test

`endif // QSPI_XIP_TEST_SV
