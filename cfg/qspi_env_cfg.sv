`ifndef QSPI_ENV_CFG_SV
`define QSPI_ENV_CFG_SV

class qspi_env_cfg extends uvm_object;
  `uvm_object_utils(qspi_env_cfg)

  qspi_apb_cfg_t apb_cfg_h;
  qspi_agent_pkg::qspi_cfg flash_cfg_h;
  axil_master_cfg axil_cfg_h;

  virtual qspi_if flash_vif;
  virtual clk_rst_irq_if clk_vif;
  virtual axil_if axil_vif;
  uvm_event reset_request;

  bit enable_apb_sb       = 1;
  bit enable_flow_sb      = 1;
  bit enable_dma_sb       = 0;
  bit enable_xip_sb       = 0;
  bit enable_apb_cov      = 1;
  bit enable_flow_cov     = 1;
  bit enable_reg_cov      = 1;
  bit enable_irq_cov      = 1;
  bit enable_dma_cov      = 0;
  bit enable_xip_cov      = 0;
  // Thu tu byte flash -> s_rdata (XIP): 1 = Little-Endian (VPlan TC_013), 0 = MSB-first (mo hinh RTL hien tai).
  // Mac dinh 0 de cac case cu giu nguyen; XIP_TC_013 tu bat 1. Ep toan cuc: +QSPI_XIP_RDATA_ORDER=LE|BE
  bit xip_rdata_le        = 0;
  bit enable_flash_agent  = 1;
  bit enable_dma_agent    = 0;
  bit enable_axil_agent   = 0;
  bit enable_sclk_chk     = 1;
  bit enable_status_chk   = 1;
  bit enable_apb_contract = 1;

  bit dma_expect_err      = 0;
  int unsigned dma_sb_errors = 0;

  int unsigned timeout_cycles = 100000;
  int unsigned transaction_timeout_cycles = 10000;

  function new(string name = "qspi_env_cfg");
    super.new(name);
    apb_cfg_h = qspi_apb_cfg_t::type_id::create("apb_cfg_h");
    flash_cfg_h = qspi_agent_pkg::qspi_cfg::type_id::create("flash_cfg_h");
    axil_cfg_h = axil_master_cfg::type_id::create("axil_cfg_h");
  endfunction

  protected function bit get_uint_arg(string prefix, output int unsigned value);
    uvm_cmdline_processor cli;
    string values[$];
    string raw;
    longint unsigned parsed;
    cli = uvm_cmdline_processor::get_inst();
    if (cli.get_arg_values(prefix, values) == 0) return 0;
    if (values.size() != 1)
      `uvm_fatal("QSPI_CFG_PLUSARG", {"Duplicate argument: ", prefix})
    raw = values[0];
    if (raw.len() == 0)
      `uvm_fatal("QSPI_CFG_PLUSARG", {"Missing value: ", prefix})
    parsed = 0;
    for (int i = 0; i < raw.len(); i++) begin
      if (raw.getc(i) < 8'h30 || raw.getc(i) > 8'h39)
        `uvm_fatal("QSPI_CFG_PLUSARG", {"Expected unsigned decimal: ", prefix, raw})
      parsed = parsed * 10 + (raw.getc(i) - 8'h30);
      if (parsed > 64'hFFFF_FFFF)
        `uvm_fatal("QSPI_CFG_PLUSARG", {"Value exceeds 32 bits: ", prefix, raw})
    end
    value = int'(parsed);
    return 1;
  endfunction

  function void apply_plusargs();
    int unsigned value;
    if ($test$plusargs("QSPI_NO_COV")) begin
      enable_apb_cov  = 0;
      enable_flow_cov = 0;
      enable_reg_cov  = 0;
      enable_irq_cov  = 0;
      enable_dma_cov  = 0;
      enable_xip_cov  = 0;
    end
    if (get_uint_arg("+QSPI_TIMEOUT_CYCLES=", value))
      timeout_cycles = value;
    if (get_uint_arg("+QSPI_TRANSACTION_TIMEOUT_CYCLES=", value))
      transaction_timeout_cycles = value;
    if (get_uint_arg("+QSPI_APB_TIMEOUT_CYCLES=", value) && apb_cfg_h != null)
      apb_cfg_h.max_wait_cycles = value;
  endfunction

  function void validate();
    if (apb_cfg_h == null || flash_cfg_h == null)
      `uvm_fatal("QSPI_ENV_CFG", "Agent configuration handle is null")
    if (clk_vif == null)
      `uvm_fatal("QSPI_ENV_CFG", "Missing clock/reset/IRQ interface")
    if (reset_request == null)
      `uvm_fatal("QSPI_ENV_CFG", "Missing testbench reset service event")
    if (timeout_cycles == 0)
      `uvm_fatal("QSPI_ENV_CFG", "QSPI_TIMEOUT_CYCLES must be greater than zero")
    if (transaction_timeout_cycles == 0)
      `uvm_fatal("QSPI_ENV_CFG", "QSPI_TRANSACTION_TIMEOUT_CYCLES must be greater than zero")
    apb_cfg_h.validate(get_full_name());
    if (flash_vif == null)
      `uvm_fatal("QSPI_ENV_CFG", "Missing QSPI pin interface")
    if (flash_cfg_h.cmd_lanes == 3 || flash_cfg_h.addr_lanes == 3 ||
        flash_cfg_h.data_lanes == 3 || flash_cfg_h.addr_bytes == 3)
      `uvm_fatal("QSPI_ENV_CFG", "Reserved QSPI lane/address encoding")
    if ((enable_flow_sb || enable_flow_cov || enable_sclk_chk) && !enable_flash_agent)
      `uvm_fatal("QSPI_ENV_CFG", "Flow/SCLK checks or coverage require enable_flash_agent=1")
    if (enable_flow_cov && !enable_flow_sb)
      `uvm_fatal("QSPI_ENV_CFG", "enable_flow_cov=1 requires enable_flow_sb=1")
    if ((enable_dma_sb || enable_dma_cov) && !enable_dma_agent)
      `uvm_fatal("QSPI_ENV_CFG", "DMA scoreboard/coverage require enable_dma_agent=1")
    if (enable_axil_agent || enable_xip_sb || enable_xip_cov) begin
      if (axil_cfg_h == null)
        `uvm_fatal("QSPI_ENV_CFG", "axil_cfg_h handle is null")
      if (axil_vif == null && axil_cfg_h.vif != null)
        axil_vif = axil_cfg_h.vif;
      else if (axil_cfg_h.vif == null && axil_vif != null)
        axil_cfg_h.vif = axil_vif;
      else if (axil_vif != axil_cfg_h.vif)
        `uvm_fatal("QSPI_ENV_CFG", "Inconsistent axil_vif and axil_cfg_h.vif bindings")
      axil_cfg_h.validate(get_full_name());
      if (timeout_cycles < axil_cfg_h.default_rvalid_timeout_cycles ||
          timeout_cycles < axil_cfg_h.default_completion_timeout_cycles) begin
        `uvm_warning("QSPI_ENV_CFG", $sformatf(
          "timeout_cycles (%0d) < AXI-Lite budgets (rvalid=%0d, completion=%0d); high-DIV/SLVERR XIP tests (DIV=7 error ~%0d ACLK) must raise +QSPI_TIMEOUT_CYCLES",
          timeout_cycles, axil_cfg_h.default_rvalid_timeout_cycles,
          axil_cfg_h.default_completion_timeout_cycles,
          axil_master_cfg::compute_budget(7, 75, 1'b1)))
      end
    end
    if ((enable_xip_sb || enable_xip_cov) && (!enable_axil_agent || !enable_flash_agent))
      `uvm_fatal("QSPI_ENV_CFG", "XIP scoreboard/coverage require enable_axil_agent=1 and enable_flash_agent=1")
  endfunction

  virtual function string convert2string();
    string description;
    description = $sformatf(
      "checks: APB=%0b FLOW=%0b DMA=%0b XIP=%0b SCLK=%0b STATUS=%0b CONTRACT=%0b; coverage: APB=%0b FLOW=%0b REG=%0b IRQ=%0b DMA=%0b XIP=%0b; flash_agent=%0b dma_agent=%0b axil_agent=%0b; timeout=%0d transaction_timeout=%0d CLK cycles\n  APB: %s",
      enable_apb_sb, enable_flow_sb, enable_dma_sb, enable_xip_sb, enable_sclk_chk, enable_status_chk, enable_apb_contract,
      enable_apb_cov, enable_flow_cov, enable_reg_cov, enable_irq_cov, enable_dma_cov, enable_xip_cov,
      enable_flash_agent, enable_dma_agent, enable_axil_agent,
      timeout_cycles, transaction_timeout_cycles,
      apb_cfg_h.convert2string());
    if (enable_axil_agent && axil_cfg_h != null)
      description = {description, "\n  AXIL: ", axil_cfg_h.convert2string()};
    return description;
  endfunction
endclass : qspi_env_cfg
`endif
