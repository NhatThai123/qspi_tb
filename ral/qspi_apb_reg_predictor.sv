`ifndef QSPI_APB_REG_PREDICTOR_SV
`define QSPI_APB_REG_PREDICTOR_SV

// Adapt the standard predictor to the subset intentionally modeled by RAL.
// Failed/aborted accesses and FIFO/banked windows cannot update fixed mirrors.
class qspi_apb_reg_predictor extends uvm_reg_predictor #(qspi_apb_item_t);
  `uvm_component_utils(qspi_apb_reg_predictor)

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  // Match the formal name "tr" in uvm_reg_predictor::write(BUSTYPE tr).
  virtual function void write(qspi_apb_item_t tr);
    if (tr==null || tr.reset_abort || tr.slverr!==1'b0 ||
        $isunknown({tr.addr,tr.write,tr.strb}) || map==null) return;
    if (map.get_reg_by_offset(tr.addr,!tr.write)==null) return;
    super.write(tr);
  endfunction
endclass
`endif
