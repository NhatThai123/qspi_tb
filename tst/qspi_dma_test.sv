// =============================================================================
// Project: VNCHIP QSPI Controller Functional Verification
// File   : qspi_dma_test.sv
// Role   : DMA Mode Test Runner
// Spec   : VNCHIP_QSPI_Controller_Specification_Rev1.1
// =============================================================================

`ifndef QSPI_DMA_TEST_SV
`define QSPI_DMA_TEST_SV

class qspi_dma_test extends qspi_base_test;
  `uvm_component_utils(qspi_dma_test)

  string selection = "smoke";

  function new(string name = "qspi_dma_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg.timeout_cycles = 2_000_000;
    cfg.transaction_timeout_cycles = 200_000;
    cfg.enable_flow_sb      = 1;
    cfg.enable_flow_cov     = 0;
    cfg.enable_status_chk   = 1;
    cfg.enable_sclk_chk     = 1;
    cfg.enable_apb_contract = 1;
    cfg.enable_dma_agent    = 1;
    cfg.enable_dma_sb       = 1;
    cfg.enable_dma_cov      = 1;
    cfg.enable_flash_agent  = 1;

    void'($value$plusargs("QSPI_DMA_CASE=%s", selection));
    if (selection inside {"dma_28", "TC_DMA_XIP_01"}) begin
      cfg.enable_axil_agent = 1;
      cfg.enable_xip_sb     = 1;
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    qspi_dma_contract_vseq s;
    phase.raise_objection(this);
    wait (cfg.clk_vif.rst_n === 1'b1);
    repeat (5) @(posedge cfg.clk_vif.clk);

    s = qspi_dma_contract_vseq::type_id::create("dma_scenario");
    s.selection = selection;
    s.start(env.virtual_seqr);

    repeat (20) @(posedge cfg.clk_vif.clk);
    phase.drop_objection(this);
  endtask
endclass : qspi_dma_test

`endif // QSPI_DMA_TEST_SV
