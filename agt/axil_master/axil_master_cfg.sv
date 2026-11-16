// =============================================================================
// Project: VNCHIP QSPI Controller Functional Verification
// File   : axil_master_cfg.sv
// Role   : Configuration object for AXI4-Lite Master Agent with Dynamic Timeout
// Spec   : ARM AMBA AXI4-Lite Protocol & VNCHIP Spec Rev 1.0 (Section 3.3, 5.7)
// =============================================================================

`ifndef AXIL_MASTER_CFG_SV
`define AXIL_MASTER_CFG_SV

class axil_master_cfg extends uvm_object;
  `uvm_object_utils(axil_master_cfg)

  virtual axil_if         vif;
  uvm_active_passive_enum is_active                          = UVM_ACTIVE;

  // --- Dynamic Multi-Tiered Timeout Budgets (in ACLK cycles) ---
  longint unsigned        default_ar_timeout_cycles          = 10000;
  longint unsigned        default_rvalid_timeout_cycles      = 25000;
  longint unsigned        default_completion_timeout_cycles  = 350000;

  function new(string name = "axil_master_cfg");
    super.new(name);
  endfunction

  virtual function void validate(string owner = "axil_master_agent");
    if (vif == null)
      `uvm_fatal("AXIL_CFG", {owner, ": missing AXI4-Lite virtual interface (vif)"})
    if (!(is_active inside {UVM_ACTIVE, UVM_PASSIVE}))
      `uvm_fatal("AXIL_CFG", {owner, ": invalid activity mode"})
  endfunction

  // Static helper to compute transaction timeout from QSPI operating parameters
  // B_normal = 2^DIV * (N_frame + N_overhead) + N_stall + N_margin
  // B_error  = 2^DIV * (N_frame + 2000 + N_overhead) + N_stall + N_margin
  static function longint unsigned compute_budget(
    int unsigned     clk_div,
    int unsigned     n_spi_frame_sclk,
    bit              is_error_path,
    longint unsigned master_stall_cycles = 0,
    longint unsigned overhead_sclk       = 16,
    longint unsigned margin_aclk         = 1000
  );
    longint unsigned divider_ratio;
    longint unsigned sclk_total;
    longint unsigned aclk_budget;

    divider_ratio = (1 << clk_div);
    sclk_total    = n_spi_frame_sclk + overhead_sclk + (is_error_path ? 2000 : 0);
    aclk_budget   = (sclk_total * divider_ratio) + master_stall_cycles + margin_aclk;
    return aclk_budget;
  endfunction

  // Convenience helper to configure dynamic multi-tiered budgets onto a sequence item
  function void configure_dynamic_budget(
    axil_master_transaction trans,
    int unsigned            clk_div,
    int unsigned            n_spi_frame_sclk,
    bit                     is_error_path,
    longint unsigned        master_stall_cycles = 0,
    int unsigned            pipeline_backlog    = 1
  );
    longint unsigned frame_budget;
    if (trans == null) return;
    frame_budget = compute_budget(clk_div, n_spi_frame_sclk, is_error_path, master_stall_cycles);
    trans.has_timeout_override         = 1'b1;
    // Scale AR timeout to accommodate in-flight transfer backlog at high CLK_DIV
    trans.ar_timeout_override          = (trans.pipeline_ar || pipeline_backlog > 1) ?
                                         (frame_budget * pipeline_backlog + default_ar_timeout_cycles) :
                                         (frame_budget > default_ar_timeout_cycles ? frame_budget : default_ar_timeout_cycles);
    trans.rvalid_timeout_override      = compute_budget(clk_div, n_spi_frame_sclk, is_error_path, 0);
    trans.completion_timeout_override  = frame_budget;
  endfunction

  virtual function string convert2string();
    return $sformatf(
      "mode=%s ar_timeout=%0d rvalid_timeout=%0d completion_timeout=%0d",
      is_active.name(), default_ar_timeout_cycles, default_rvalid_timeout_cycles,
      default_completion_timeout_cycles);
  endfunction

endclass : axil_master_cfg

`endif // AXIL_MASTER_CFG_SV
