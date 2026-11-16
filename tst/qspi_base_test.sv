`ifndef QSPI_BASE_TEST_SV
`define QSPI_BASE_TEST_SV

// Shared DUT/environment setup. Concrete tests configure mode-specific
// checks/agents in build_phase and run virtual sequences in run_phase.
class qspi_base_test extends uvm_test;
  `uvm_component_utils(qspi_base_test)
  qspi_env env;
  qspi_env_cfg cfg;

  function new(string name = "qspi_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg = qspi_env_cfg::type_id::create("cfg");
    env = qspi_env::type_id::create("env", this);
    qspi_configurator::install(this, cfg, env);
  endfunction
endclass : qspi_base_test

`endif
