
class qspi_xip_axi_b2b_reads_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_axi_b2b_reads_test)

  function new(string name = "qspi_xip_axi_b2b_reads_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_axi_b2b_reads";
    canon_case = "XIP_TC_010";
  endfunction
endclass : qspi_xip_axi_b2b_reads_test

// XIP_TC_011 | AXI4-Lite Protocol | P1 | quet ngau nhien 8 gia tri s_arprot[2:0], moi lan doc phai OKAY va cung du lieu
class qspi_xip_axi_arprot_invariance_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_axi_arprot_invariance_test)

  function new(string name = "qspi_xip_axi_arprot_invariance_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_axi_arprot_invariance";
    canon_case = "XIP_TC_011";
  endfunction
endclass : qspi_xip_axi_arprot_invariance_test

// XIP_TC_012 | AXI4-Lite Protocol | P2 | doc dia chi lech offset 1/2/3 (XIP_EN=1), ghi nhan dac tinh bien
class qspi_xip_axi_unaligned_addr_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_axi_unaligned_addr_test)

  function new(string name = "qspi_xip_axi_unaligned_addr_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_axi_unaligned_addr";
    canon_case = "XIP_TC_012";
  endfunction
endclass : qspi_xip_axi_unaligned_addr_test

// XIP_TC_013 | Endianness & Boundaries | P0 | flash 12 34 56 78 -> s_rdata phai la 32'h7856_3412 (Little-Endian)
class qspi_xip_endianness_byte_packing_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_endianness_byte_packing_test)

  function new(string name = "qspi_xip_endianness_byte_packing_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_endianness_byte_packing";
    canon_case = "XIP_TC_013";
  endfunction
endclass : qspi_xip_endianness_byte_packing_test

// XIP_TC_014 | Endianness & Boundaries | P0 | ADDR_BYTES=3-byte, dia chi ngau nhien 0x000000..0xFFFFFF, SPI phat dung 24 bit
class qspi_xip_addr_3byte_mode_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_addr_3byte_mode_test)

  function new(string name = "qspi_xip_addr_3byte_mode_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_addr_3byte_mode";
    canon_case = "XIP_TC_014";
  endfunction
endclass : qspi_xip_addr_3byte_mode_test

// XIP_TC_015 | Endianness & Boundaries | P0 | ADDR_BYTES=4-byte, dia chi vung cao 0x0100_0000..0x02FF_FFFF, SPI phat dung 32 bit
class qspi_xip_addr_4byte_mode_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_addr_4byte_mode_test)

  function new(string name = "qspi_xip_addr_4byte_mode_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_addr_4byte_mode";
    canon_case = "XIP_TC_015";
  endfunction
endclass : qspi_xip_addr_4byte_mode_test

// XIP_TC_016 | Endianness & Boundaries | P1 | 4-byte mode, doc 0x00FF_FFFC roi 0x0100_0000, du lieu dung, FSM khong treo
class qspi_xip_addr_boundary_16mb_cross_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_addr_boundary_16mb_cross_test)

  function new(string name = "qspi_xip_addr_boundary_16mb_cross_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_addr_boundary_16mb_cross";
    canon_case = "XIP_TC_016";
  endfunction
endclass : qspi_xip_addr_boundary_16mb_cross_test

// XIP_TC_017 | Endianness & Boundaries | P1 | All 0/All 1/Walking 1/Walking 0/0x5555AAAA, so khop 100% tung bit
class qspi_xip_data_stress_patterns_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_data_stress_patterns_test)

  function new(string name = "qspi_xip_data_stress_patterns_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_data_stress_patterns";
    canon_case = "XIP_TC_017";
  endfunction
endclass : qspi_xip_data_stress_patterns_test

// =============================================================================
// qspi_xip_vplan_test: chay LIEN TIEP ca 8 case VPlan (XIP_TC_010..017) trong 1 simulation.
//   make run TEST=qspi_xip_vplan_test [COV_EN=1] [SEED=n]
// Moi case tao 1 vseq moi (clear flash + configure_xip lai tu dau). Knob endianness duoc
// khoi phuc ve mac dinh truoc moi case (XIP_TC_013 tu bat LE, khong de anh huong case sau).
// Muon tach tung case de de debug: dung 8 test rieng o tren hoac make run_xip_vplan.
// =============================================================================
class qspi_xip_vplan_test extends qspi_xip_test;
  `uvm_component_utils(qspi_xip_vplan_test)

  string vplan_cases[$];
  string vplan_names[$];

  function new(string name = "qspi_xip_vplan_test", uvm_component parent = null);
    super.new(name, parent);
    vplan_cases = {"XIP_TC_010", "XIP_TC_011", "XIP_TC_012", "XIP_TC_013",
                   "XIP_TC_014", "XIP_TC_015", "XIP_TC_016", "XIP_TC_017"};
    vplan_names = {"xip_axi_b2b_reads", "xip_axi_arprot_invariance", "xip_axi_unaligned_addr",
                   "xip_endianness_byte_packing", "xip_addr_3byte_mode", "xip_addr_4byte_mode",
                   "xip_addr_boundary_16mb_cross", "xip_data_stress_patterns"};
  endfunction

  virtual function void select_case();
    super.select_case();            // giu xu ly +QSPI_XIP_RDATA_ORDER
    xip_case   = "xip_vplan";
    canon_case = "XIP_VPLAN";
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (cfg.timeout_cycles < 8_000_000)
      cfg.timeout_cycles = 8_000_000;   // 8 case noi tiep nhau
  endfunction

  // Reset DUT giua cac case de loi cua case truoc (vd: bus AXI-Lite bi ket) khong lan sang case sau.
  virtual task reset_between_cases();
    cfg.reset_request.trigger();
    wait (cfg.clk_vif.rst_n === 1'b0);
    wait (cfg.clk_vif.rst_n === 1'b1);
    repeat (4) @(posedge cfg.clk_vif.clk);
  endtask

  virtual task run_phase(uvm_phase phase);
    qspi_xip_contract_vseq v;
    qspi_xip_contract_vseq bad_h;
    uvm_report_server rs;
    int unsigned err_before, err_delta, wedge_before, wedge_delta;
    int unsigned res_err[$], res_wedge[$];
    bit saved_le;
    int unsigned n_pass = 0, n_fail = 0;

    phase.raise_objection(this, "Running qspi_xip_vplan_test");
    wait (cfg.clk_vif.rst_n === 1'b1);
    repeat (2) @(posedge cfg.clk_vif.clk);

    rs       = uvm_report_server::get_server();
    saved_le = cfg.xip_rdata_le;
    foreach (vplan_cases[i]) begin
      `uvm_info("XIP_VPLAN", $sformatf("===== start %s (%s) =====", vplan_cases[i], vplan_names[i]), UVM_LOW)
      cfg.xip_rdata_le = saved_le;
      err_before   = rs.get_severity_count(UVM_ERROR) + rs.get_severity_count(UVM_FATAL);
      wedge_before = rs.get_id_count("AXIL_BUS_WEDGED");
      v = qspi_xip_contract_vseq::type_id::create($sformatf("vseq_%s", vplan_cases[i]));
      v.xip_case = vplan_cases[i];
      v.start(env.virtual_seqr);
      repeat (8) @(posedge cfg.clk_vif.clk);
      reset_between_cases();              // don dep + ngan loi day chuyen
      repeat (8) @(posedge cfg.clk_vif.clk);
      err_delta   = rs.get_severity_count(UVM_ERROR) + rs.get_severity_count(UVM_FATAL) - err_before;
      wedge_delta = rs.get_id_count("AXIL_BUS_WEDGED") - wedge_before;
      res_err.push_back(err_delta);
      res_wedge.push_back(wedge_delta);
      if (v.seq_error_count != 0 && bad_h == null)
        bad_h = v;
      vseq_h = v;
      `uvm_info("XIP_VPLAN", $sformatf("===== done  %s (seq_errors=%0d, uvm_errors=%0d) =====",
                vplan_cases[i], v.seq_error_count, err_delta), UVM_LOW)
    end
    cfg.xip_rdata_le = saved_le;
    if (bad_h != null)
      vseq_h = bad_h;                   // verdict cuoi dua tren case loi dau tien

    // ---- Bang ket qua tung test (luon in, khong phu thuoc verbosity) ----
    `uvm_info("XIP_VPLAN_SUMMARY", "================ XIP VPlan - ket qua tung test ================", UVM_NONE)
    foreach (vplan_cases[i]) begin
      if (res_err[i] == 0) n_pass++; else n_fail++;
      `uvm_info("XIP_VPLAN_SUMMARY", $sformatf("  %s  %s  %s uvm_errors=%0d%s",
                (res_err[i] == 0) ? "PASS" : "FAIL", vplan_cases[i], vplan_names[i], res_err[i],
                (res_wedge[i] != 0) ? "  [bus AXI-Lite bi ket - DUT khong tra rvalid]" : ""), UVM_NONE)
    end
    `uvm_info("XIP_VPLAN_SUMMARY", $sformatf("  TONG: PASS=%0d FAIL=%0d (tren %0d test)",
              n_pass, n_fail, vplan_cases.size()), UVM_NONE)
    `uvm_info("XIP_VPLAN_SUMMARY", "===============================================================", UVM_NONE)

    repeat (4) @(posedge cfg.clk_vif.clk);
    phase.drop_objection(this, "Completed qspi_xip_vplan_test");
  endtask
endclass : qspi_xip_vplan_test

`endif // QSPI_XIP_VPLAN_TEST_SV
