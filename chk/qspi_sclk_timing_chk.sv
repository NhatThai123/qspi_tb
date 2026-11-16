`ifndef QSPI_SCLK_TIMING_CHK_SV
`define QSPI_SCLK_TIMING_CHK_SV

// Observes the DUT clocks; never drives an interface. Consecutive SCLK
// rising edges must be 2^CLK_DIV system clock cycles apart, including the
// CLK_DIV=0 bypass (one system clock period).
class qspi_sclk_timing_chk extends uvm_component;
  `uvm_component_utils(qspi_sclk_timing_chk)
  typedef qspi_apb_item_t apb_item_t;
  uvm_analysis_imp #(apb_item_t, qspi_sclk_timing_chk) apb_imp;
  qspi_env_cfg cfg; // Assigned by the parent before child build.
  longint unsigned core_edges, previous_sclk_edge;
  bit cs_active, has_previous;
  bit [2:0] exp_active_clk_div;
  bit active_cpol, active_cpha;
  bit [2:0] exp_clk_div;
  bit programmed_cpol, programmed_cpha;
  bit has_first_edge, has_first_sample_edge;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    apb_imp = new("apb_imp", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg == null || cfg.clk_vif == null || cfg.flash_vif == null)
      `uvm_fatal("QSPI_SCLK_CFG", "Missing qspi_env_cfg / clk_vif / flash_vif")
  endfunction


  function void write(apb_item_t t);
    if (cfg == null || cfg.clk_vif == null) return;
    if (t == null || t.reset_abort || t.slverr !== 1'b0 ||
        t.write !== 1'b1 || cfg.clk_vif.rst_n!==1'b1) return;
    if (t.addr==QSPI_REG_CLK_DIV && t.strb[0]) begin
      if (cs_active && t.wdata[2:0]!==exp_active_clk_div)
        `uvm_error("QSPI_SCLK_PROGRAM", "Clock divider changed while CS active")
      exp_clk_div=t.wdata[2:0];
    end
    if (t.addr==QSPI_REG_CTRL && t.strb[0]) begin
      if (cs_active && (t.wdata[3]!==active_cpol || t.wdata[4]!==active_cpha))
        `uvm_error("QSPI_SCLK_PROGRAM", "SPI mode changed while CS active")
      programmed_cpol=t.wdata[3]; programmed_cpha=t.wdata[4];
    end
  endfunction

  task automatic count_core_clock();
    forever begin
      @(posedge cfg.clk_vif.clk or negedge cfg.clk_vif.rst_n);
      if (cfg.clk_vif.rst_n !== 1'b1) begin
        core_edges=0;
        exp_clk_div=0; programmed_cpol=0; programmed_cpha=0;
      end
      else core_edges++;
    end
  endtask

  task automatic track_cs();
    forever begin
      @(negedge cfg.flash_vif.qspi_cs_n or negedge cfg.clk_vif.rst_n);
      if (cfg.clk_vif.rst_n !== 1'b1) begin
        cs_active = 0;
        has_previous = 0;
        has_first_edge = 0;
        has_first_sample_edge = 0;
        continue;
      end
      if (cfg.flash_vif.qspi_cs_n !== 1'b0) begin
        `uvm_error("QSPI_SCLK_XZ", "Unknown (X/Z) transition observed on QSPI CS_N")
        cs_active = 0;
        has_previous = 0;
        continue;
      end
      cs_active = 1;
      // Golden clock mode comes from APB request history, independently of
      // the profile used to configure the flash responder.
      exp_active_clk_div = exp_clk_div;
      active_cpol = programmed_cpol;
      active_cpha = programmed_cpha;
      has_previous = 0;
      has_first_edge = 0;
      has_first_sample_edge = 0;
      @(posedge cfg.flash_vif.qspi_cs_n or negedge cfg.clk_vif.rst_n);
      if (cfg.clk_vif.rst_n === 1'b1 && cfg.flash_vif.qspi_cs_n !== 1'b1)
        `uvm_error("QSPI_SCLK_XZ", "Unknown (X/Z) deassertion observed on QSPI CS_N")
      cs_active = 0;
      has_previous = 0;
    end
  endtask

  // Observe leading edge polarity (CPOL) and sample-phase alignment (CPHA).
  // Sample edge is leading (!active_cpol) for CPHA=0 and trailing (active_cpol) for CPHA=1.
  task automatic check_leading_edge();
    bit sample_is_posedge;
    forever begin
      @(posedge cfg.flash_vif.qspi_sclk or negedge cfg.flash_vif.qspi_sclk);
      if (cfg.clk_vif.rst_n !== 1'b1) continue;
      if ($isunknown(cfg.flash_vif.qspi_sclk)) begin
        `uvm_error("QSPI_SCLK_XZ", "Unknown (X/Z) transition on QSPI SCLK")
        continue;
      end
      sample_is_posedge = (active_cpol == active_cpha);
      if (cs_active && cfg.flash_vif.qspi_cs_n === 1'b0) begin
        if (!has_first_sample_edge && (cfg.flash_vif.qspi_sclk === sample_is_posedge)) begin
          has_first_sample_edge = 1;
          if (active_cpha && !has_first_edge)
            `uvm_error("QSPI_SCLK_CPHA", "CPHA=1 sampled before a leading launch edge occurred")
          if ($isunknown(cfg.flash_vif.qspi_io0))
            `uvm_error("QSPI_SCLK_CPHA", "First serial command bit on IO0 is X/Z at first sample edge")
        end
      end
      #1ps; // qspi_chk_pkg precision is 1ps; allow edge updates to settle.
      if (cs_active && cfg.clk_vif.rst_n===1'b1 &&
          cfg.flash_vif.qspi_cs_n===1'b0 && !has_first_edge) begin
        has_first_edge=1;
        if (cfg.flash_vif.qspi_sclk !== !active_cpol)
          `uvm_error("QSPI_SCLK_CPOL", "First active SCLK edge has the wrong leading polarity for CPOL")
      end
    end
  endtask

  task automatic check_period();
    longint unsigned act_cycles, exp_cycles;
    forever begin
      @(posedge cfg.flash_vif.qspi_sclk);
      if (cfg.clk_vif.rst_n !== 1'b1 || $isunknown(cfg.flash_vif.qspi_sclk)) continue;
      #1ps; // One package precision tick lets coincident CLK/SCLK counters settle.
      if (!cs_active || cfg.clk_vif.rst_n !== 1'b1 ||
          cfg.flash_vif.qspi_cs_n !== 1'b0) continue;
      if (has_previous) begin
        act_cycles = core_edges - previous_sclk_edge;
        exp_cycles = 64'(1) << exp_active_clk_div;
        if (act_cycles != exp_cycles)
          `uvm_error("QSPI_SCLK_DIV", $sformatf(
            "CLK_DIV=%0d expects %0d CLK cycles/SCLK, observed %0d",
            exp_active_clk_div, exp_cycles, act_cycles))
      end
      previous_sclk_edge = core_edges;
      has_previous = 1;
    end
  endtask

  task run_phase(uvm_phase phase);
    if (cfg == null || cfg.clk_vif == null || cfg.flash_vif == null)
      `uvm_fatal("QSPI_SCLK_CFG", "Missing qspi_env_cfg / clk_vif / flash_vif in run_phase")
    fork
      count_core_clock();
      track_cs();
      check_period();
      check_leading_edge();
    join
  endtask
endclass : qspi_sclk_timing_chk
`endif
