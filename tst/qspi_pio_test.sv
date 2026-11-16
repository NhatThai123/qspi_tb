// One runner; scenario selection belongs to the project virtual sequence.
class qspi_pio_test extends qspi_base_test;
  `uvm_component_utils(qspi_pio_test)
  string selection="smoke";
  function new(string name="qspi_pio_test",uvm_component parent=null);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // The timing sweep includes all 32 mode/divider pairs in both directions.
    // CLI overrides are applied later by env build and retain final authority.
    cfg.timeout_cycles=4_000_000;
    cfg.transaction_timeout_cycles=200_000;
    void'($value$plusargs("QSPI_PIO_CASE=%s",selection));
    if (selection inside {"csr","apb","apb_reset",
                          "001","002","003","004","005","027",
                          "1","2","3","4","5","27",
                          "tc001","tc002","tc003","tc004","tc005","tc027",
                          "tc1","tc2","tc3","tc4","tc5"}) begin
      cfg.enable_apb_sb=1;
      cfg.enable_flow_sb=0;
      cfg.enable_sclk_chk=0;
      cfg.enable_flow_cov=0;
      cfg.enable_flash_agent=0;
      cfg.apb_cfg_h.check_read_data_known=1;
    end
  endfunction
  task run_phase(uvm_phase phase);
    qspi_pio_contract_vseq s;
    phase.raise_objection(this);
    wait (cfg.clk_vif.rst_n===1'b1);
    s=qspi_pio_contract_vseq::type_id::create("pio_scenario");
    s.selection=selection;
    s.start(env.virtual_seqr);
    repeat (2) @(posedge cfg.clk_vif.clk);
    if (cfg.enable_flow_sb && !(selection inside {"reset","fifo_reset","028","28","tc028","065","65","tc065","071","71","tc071"})) begin
      if (s.cmd_count > 0 && env.flow_sb.issue_count != s.cmd_count)
        `uvm_error("QSPI_PIO_OUTCOME_COUNT",$sformatf(
          "Expected %0d issued commands; issue=%0d",
          s.cmd_count,env.flow_sb.issue_count))
    end
    if (cfg.enable_flow_sb)
      `uvm_info("QSPI_PIO_COUNTS",$sformatf(
        "issued=%0d checked=%0d success=%0d expected_error=%0d",
        env.flow_sb.issue_count,env.flow_sb.pio_outcomes,
        env.flow_sb.pio_successes,env.flow_sb.pio_errors),UVM_LOW)
    phase.drop_objection(this);
  endtask
  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (selection inside {"csr","apb","apb_reset"}) begin
      if (env.reg_cov!=null && env.reg_cov.trigger_count!=0)
        `uvm_error("QSPI_APB_SCOPE","APB-only scenario issued a serial command trigger")
    end
    if (selection inside {"apb","apb_reset"}) begin
      if (env.apb_sb.reset_aborts!=4)
        `uvm_error("QSPI_APB_RESET_COUNT",$sformatf(
          "Expected four monitor-observed reset aborts, got %0d",env.apb_sb.reset_aborts))
      for (int access_phase=0;access_phase<2;access_phase++)
        for (int direction=0;direction<2;direction++)
          if (env.apb_sb.reset_abort_kind[access_phase][direction]!=1)
            `uvm_error("QSPI_APB_RESET_KIND",$sformatf(
              "Expected one abort for phase=%0d write=%0d, got %0d",
              access_phase,direction,env.apb_sb.reset_abort_kind[access_phase][direction]))
    end
  endfunction
endclass
