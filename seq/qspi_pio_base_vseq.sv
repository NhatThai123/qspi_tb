class qspi_pio_base_vseq extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(qspi_pio_base_vseq)
  `uvm_declare_p_sequencer(qspi_vsequencer)
  typedef apb_single_read_seq #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) read_seq_t;
  typedef apb_single_write_seq #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) write_seq_t;
  bit allow_reset_abort, reset_aborted;

  function new(string name = "qspi_pio_base_vseq");
    super.new(name);
  endfunction

  virtual task pre_body();
    if (p_sequencer == null || p_sequencer.cfg == null ||
        p_sequencer.apb_seqr == null || p_sequencer.ral_model == null)
      `uvm_fatal("QSPI_PIO_BIND", "PIO sequence requires the active APB project virtual sequencer")
  endtask

  // Bus acceptance/progress is required to execute stimulus. Functional data,
  // CSR, IRQ and timing expectations remain in passive project checkers.
  task read_csr(bit [11:0] address, output logic [31:0] data);
    read_seq_t s;
    uvm_reg r;
    uvm_status_e status;
    uvm_reg_data_t value;
    if (allow_reset_abort && p_sequencer.cfg.clk_vif.rst_n!==1'b1) reset_aborted=1;
    if (reset_aborted) begin data=0; return; end
    r = p_sequencer.ral_model.get_fixed_csr(address, 1);
    // Reset-abort scenarios keep the raw item's explicit reset_abort result.
    // A RAL read performs a bus access, never a mirror-only get().
    if (r != null && !allow_reset_abort) begin
      r.read(status, value, UVM_FRONTDOOR,
             p_sequencer.ral_model.default_map, this);
      if (status != UVM_IS_OK)
        `uvm_fatal("QSPI_PIO_RAL", $sformatf("Cannot execute RAL read at %03h", address))
      data = value[31:0];
      if ($isunknown(data))
        `uvm_fatal("QSPI_PIO_RAL", $sformatf("Unknown CSR read at %03h", address))
      return;
    end
    s = read_seq_t::type_id::create("pio_read");
    s.addr = address;
    s.prot = 0;
    s.start(p_sequencer.apb_seqr, this);
    if (s.result!=null && s.result.reset_abort && allow_reset_abort) begin
      reset_aborted=1; data=0; return;
    end
    if (s.result == null || s.result.reset_abort || s.result.slverr !== 1'b0)
      `uvm_fatal("QSPI_PIO_APB", $sformatf("Cannot execute read at %03h", address))
    data = s.result.rdata;
    if (address!=QSPI_REG_READ_RX && $isunknown(data))
      `uvm_fatal("QSPI_PIO_APB", $sformatf("Cannot use unknown software read at %03h", address))
  endtask

  task write_csr(bit [11:0] address, bit [31:0] data, bit [3:0] strb = 4'hf);
    write_seq_t s;
    uvm_reg r;
    uvm_status_e status;
    if (allow_reset_abort && p_sequencer.cfg.clk_vif.rst_n!==1'b1) reset_aborted=1;
    if (reset_aborted) return;
    r = p_sequencer.ral_model.get_fixed_csr(address, 0);
    // Whole-register writes use RAL. Explicit byte strobes remain raw APB:
    // uvm_reg::write does not expose the bus byte-enable argument.
    if (r != null && strb == 4'hf && !allow_reset_abort) begin
      r.write(status, data, UVM_FRONTDOOR,
              p_sequencer.ral_model.default_map, this);
      if (status != UVM_IS_OK)
        `uvm_fatal("QSPI_PIO_RAL", $sformatf("Cannot execute RAL write at %03h", address))
      return;
    end
    s = write_seq_t::type_id::create("pio_write");
    s.addr = address;
    s.data = data;
    s.strb = strb;
    s.prot = 0;
    s.start(p_sequencer.apb_seqr, this);
    if (s.result!=null && s.result.reset_abort && allow_reset_abort) begin
      reset_aborted=1; return;
    end
    if (s.result == null || s.result.reset_abort || s.result.slverr !== 1'b0)
      `uvm_fatal("QSPI_PIO_APB", $sformatf("Cannot execute write at %03h", address))
  endtask

  task wait_idle();
    logic [31:0] status;
    do read_csr(QSPI_REG_STATUS, status); while (status[0]);
  endtask

  // Intentionally invalid addresses use raw access: the passive CSR checker
  // owns PSLVERR expectations, unlike normal configuration helpers.
  task raw_access(bit write_direction, bit [11:0] address,
                  bit [31:0] data=0, bit [3:0] strb=4'hf,
                  bit [2:0] protection=0);
    if (write_direction) begin
      write_seq_t s;
      s=write_seq_t::type_id::create("pio_raw_write");
      s.addr=address; s.data=data; s.strb=strb; s.prot=protection;
      s.start(p_sequencer.apb_seqr,this);
    end else begin
      read_seq_t s;
      s=read_seq_t::type_id::create("pio_raw_read");
      s.addr=address; s.prot=protection;
      s.start(p_sequencer.apb_seqr,this);
    end
  endtask

  // Request the top's reset service; no protocol agent drives clocks/reset.
  task request_reset();
    p_sequencer.cfg.reset_request.trigger();
    wait (p_sequencer.cfg.clk_vif.rst_n===1'b0);
    wait (p_sequencer.cfg.clk_vif.rst_n===1'b1);
    repeat (2) @(posedge p_sequencer.cfg.clk_vif.clk);
  endtask
endclass
