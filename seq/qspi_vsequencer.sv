// Project coordination stays above the reusable protocol agents.
class qspi_vsequencer extends uvm_sequencer #(uvm_sequence_item);
  `uvm_component_utils(qspi_vsequencer)
  apb_sequencer #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) apb_seqr;
  axi_slave_driver    axi_drv;
  axil_master_sequencer axil_seqr;
  qspi_env_cfg cfg;
  qspi_reg_block ral_model;
  qspi_apb_contract_chk apb_contract;
  qspi_xip_sb xip_sb;
  qspi_agent_pkg::qspi_flash_slave flash_slave;
  uvm_analysis_port #(qspi_cmd_intent) cmd_intent_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cmd_intent_ap = new("cmd_intent_ap", this);
  endfunction

endclass
