// Coverage of fields published by the teammate QSPI transaction.
class qspi_spi_cov extends uvm_subscriber #(qspi_transaction);
  `uvm_component_utils(qspi_spi_cov)
  qspi_env_cfg cfg;
  int unsigned publication_count=0;
  covergroup spi_cg with function sample(qspi_transaction t);
    option.per_instance=1;
    cp_opcode: coverpoint t.opcode {
      bins cmds[] = {8'h9f,8'h05,8'h06,8'h04,8'h02,8'h32,8'h03,
                     8'h0b,8'h3b,8'h6b,8'heb,8'h20,8'hd8,8'hc7};
      bins other = default;
    }
    // These are reported values. The API cannot distinguish an absent phase
    // from a phase that was captured as zero.
    cp_reported_address: coverpoint t.addr iff (t.addr_bytes != 2'b00) {
      bins zero={0}; bins last24={32'h00ff_ffff};
      bins first32={32'h0100_0000}; bins last32={32'hffff_ffff};
      bins other=default;
    }
    cp_reported_mode: coverpoint t.mode_bits iff (t.mode_en) {
      bins zero={0}; bins ones={255}; bins other=default;
    }
    cp_reported_length: coverpoint t.data.size() {
      bins none={0}; bins partial[]={[1:3]}; bins word={4};
      bins below_fifo={[5:15]}; bins fifo={16}; bins beyond_fifo={[17:31]};
      bins stream={[32:$]};
    }
  endgroup

  function new(string name="qspi_spi_cov",uvm_component parent=null);
    super.new(name,parent);
    spi_cg=new();
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg==null && !uvm_config_db#(qspi_env_cfg)::get(this,"","cfg",cfg))
      `uvm_fatal("QSPI_SPI_COV","Missing qspi_env_cfg")
    if (cfg.clk_vif==null)
      `uvm_fatal("QSPI_SPI_COV","Missing clk_vif in qspi_env_cfg")
  endfunction

  virtual function void write(qspi_transaction t);
    if (t==null || cfg==null || cfg.clk_vif==null) return;
    if (cfg.clk_vif.rst_n===1'b1 && !t.aborted_early && !$isunknown(t.opcode) &&
        ((t.addr_bytes == 2'b00) || !$isunknown(t.addr)) &&
        (!t.mode_en || !$isunknown(t.mode_bits))) spi_cg.sample(t);
    publication_count++;
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("QSPI_SPI_COV",$sformatf(
      "agent-publications=%0d reported-fields=%.2f percent; lane/direction use decode profile, not DUT OE measurement",
      publication_count,spi_cg.get_inst_coverage()),UVM_HIGH)
  endfunction
endclass : qspi_spi_cov
