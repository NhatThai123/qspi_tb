`ifndef QSPI_CONFIGURATOR_SV
`define QSPI_CONFIGURATOR_SV

// Bind interfaces on the actual environment. validate() runs in env build.
class qspi_configurator;
  static function void install(uvm_component owner, qspi_env_cfg cfg,
                               uvm_component target);
    if (owner == null || target == null || cfg == null)
      `uvm_fatal("QSPI_CFG_BIND", "install requires owner, cfg and target")
    // Missing interfaces remain null for the single validation pass.
    if (cfg.apb_cfg_h != null)
      void'(uvm_config_db #(qspi_apb_vif_t)::get(
        owner, "", "apb_vif", cfg.apb_cfg_h.apb_vif));
    void'(uvm_config_db #(virtual clk_rst_irq_if)::get(
      owner, "", "clk_vif", cfg.clk_vif));
    void'(uvm_config_db #(uvm_event)::get(
      owner, "", "reset_request", cfg.reset_request));
    if (cfg.flash_cfg_h != null)
      void'(uvm_config_db #(virtual qspi_if)::get(
        owner, "", "flash_vif", cfg.flash_vif));
    if (cfg.flash_cfg_h != null)
      uvm_config_db #(virtual qspi_if)::set(
        target, "flash_agt*", "qspi_vif", cfg.flash_vif);
    if (cfg.axil_cfg_h != null && cfg.axil_cfg_h.vif != null) begin
      if (cfg.axil_vif == null)
        cfg.axil_vif = cfg.axil_cfg_h.vif;
    end else begin
      void'(uvm_config_db #(virtual axil_if)::get(
        owner, "", "axil_vif", cfg.axil_vif));
      if (cfg.axil_cfg_h != null && cfg.axil_cfg_h.vif == null)
        cfg.axil_cfg_h.vif = cfg.axil_vif;
    end
    uvm_config_db #(qspi_env_cfg)::set(target, "", "cfg", cfg);
  endfunction
endclass : qspi_configurator
`endif
