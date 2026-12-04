`ifndef QSPI_XIP_READ_SEQ_SV
`define QSPI_XIP_READ_SEQ_SV

class qspi_xip_read_seq extends uvm_sequence #(axil_master_transaction);
  `uvm_object_utils(qspi_xip_read_seq)

  rand logic [31:0] addr = 32'h0000_0100;
  rand logic [2:0]  prot = 3'b000;

  rand int unsigned pre_arvalid_delay_cycles = 0;
  rand int unsigned rready_delay_cycles      = 0;
  rand bit          rready_default_high      = 1'b1;
  rand bit          pipeline_ar              = 1'b0;

  rand bit          has_timeout_override        = 1'b0;
  rand bit          expect_ar_timeout           = 1'b0;
  rand int unsigned ar_timeout_override         = 0;
  rand int unsigned rvalid_timeout_override     = 0;
  rand int unsigned completion_timeout_override = 0;

  // Dynamic budget inputs (applied via axil_master_cfg::configure_dynamic_budget when use_dynamic_budget=1)
  bit          use_dynamic_budget   = 1'b0;
  int unsigned dyn_clk_div          = 1;
  int unsigned dyn_frame_sclk_edges = 75;
  bit          dyn_is_err_path      = 1'b0;
  int unsigned dyn_pipeline_backlog = 1;
  axil_master_cfg axil_cfg_h        = null;

  axil_master_transaction rsp_tr;

  constraint c_default_delays {
    soft pre_arvalid_delay_cycles    == 0;
    soft rready_delay_cycles         == 0;
    soft rready_default_high         == 1'b1;
    soft pipeline_ar                 == 1'b0;
    soft has_timeout_override        == 1'b0;
    soft expect_ar_timeout           == 1'b0;
    soft ar_timeout_override         == 0;
    soft rvalid_timeout_override     == 0;
    soft completion_timeout_override == 0;
  }

  function new(string name = "qspi_xip_read_seq");
    super.new(name);
  endfunction

  virtual task body();
    req = axil_master_transaction::type_id::create("req");
    start_item(req);
    req.addr        = this.addr;
    req.prot        = this.prot;
    req.ar_delay    = this.pre_arvalid_delay_cycles;
    req.ready_delay = this.rready_delay_cycles;
    req.rready_mode = this.rready_default_high
                    ? AXIL_RREADY_PRE_ASSERT
                    : AXIL_RREADY_POST_VALID;
    req.pipeline_ar       = this.pipeline_ar;
    req.expect_ar_timeout = this.expect_ar_timeout;
    if (use_dynamic_budget) begin
      if (axil_cfg_h == null)
        `uvm_fatal("XIP_READ_SEQ_CFG", "use_dynamic_budget=1 requires non-null axil_cfg_h")
      axil_cfg_h.configure_dynamic_budget(
        req, dyn_clk_div, dyn_frame_sclk_edges, dyn_is_err_path,
        this.rready_delay_cycles, dyn_pipeline_backlog);
      if (this.expect_ar_timeout && this.ar_timeout_override > 0)
        req.ar_timeout_override = this.ar_timeout_override;
    end else if (has_timeout_override || expect_ar_timeout) begin
      req.has_timeout_override        = 1'b1;
      req.ar_timeout_override         = this.ar_timeout_override;
      req.rvalid_timeout_override     = this.rvalid_timeout_override;
      req.completion_timeout_override = this.completion_timeout_override;
    end
    finish_item(req);
    if (this.pipeline_ar)
      get_response(rsp_tr);
    else
      rsp_tr = req;
  endtask

endclass : qspi_xip_read_seq

// -----------------------------------------------------------------------------
// Pipelined Back-to-Back AXI4-Lite Read Sequence (pipeline_ar = 1)
// Executes directly on axil_master_sequencer for native start_item/get_response.
// -----------------------------------------------------------------------------
class qspi_xip_b2b_burst_seq extends uvm_sequence #(axil_master_transaction);
  `uvm_object_utils(qspi_xip_b2b_burst_seq)

  logic [31:0]            addrs[$];
  logic [2:0]             prot                = 3'b000;
  bit                     use_dynamic_budget  = 1'b1;
  int unsigned            dyn_clk_div         = 1;
  int unsigned            dyn_frame_sclk_edges = 75;
  bit                     dyn_is_err_path     = 1'b0;
  int unsigned            ar_gap              = 0;   // so chu ky nghi truoc moi AR (0 = back-to-back that su)
  axil_master_cfg         axil_cfg_h          = null;
  axil_master_transaction rsp_qs[$];

  function new(string name = "qspi_xip_b2b_burst_seq");
    super.new(name);
  endfunction

  virtual task body();
    axil_master_transaction req_item;
    axil_master_transaction rsp_item;
    int unsigned n_items;
    n_items = addrs.size();
    rsp_qs.delete();
    if (n_items == 0) return;

    for (int unsigned k = 0; k < n_items; k++) begin
      req_item = axil_master_transaction::type_id::create($sformatf("b2b_req_%0d", k));
      start_item(req_item);
      req_item.addr        = addrs[k];
      req_item.prot        = prot;
      req_item.ar_delay    = ar_gap;
      req_item.ready_delay = 0;
      req_item.rready_mode = AXIL_RREADY_PRE_ASSERT;
      req_item.pipeline_ar = 1'b1;
      if (use_dynamic_budget && axil_cfg_h != null) begin
        axil_cfg_h.configure_dynamic_budget(
          req_item, dyn_clk_div, dyn_frame_sclk_edges, dyn_is_err_path, 0, n_items);
      end
      finish_item(req_item);
    end

    for (int unsigned k = 0; k < n_items; k++) begin
      get_response(rsp_item);
      rsp_qs.push_back(rsp_item);
    end
  endtask
endclass : qspi_xip_b2b_burst_seq

`endif // QSPI_XIP_READ_SEQ_SV
