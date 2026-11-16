`ifndef QSPI_CSR_REG_SV
`define QSPI_CSR_REG_SV

// A CSR's UVM fields describe access policy; no bus protocol lives here.
class qspi_csr_reg extends uvm_reg;
  `uvm_object_utils(qspi_csr_reg)
  protected bit [31:0] occupied;

  function new(string name = "qspi_csr_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  function void define_field(string field_name, int unsigned width,
                          int unsigned lsb, string access,
                          bit is_volatile = 0,
                          uvm_reg_data_t reset_value = 0);
    uvm_reg_field f;
    bit [31:0] mask;
    if (width == 0 || width > 32 || lsb + width > 32)
      `uvm_fatal("QSPI_RAL_LAYOUT", {get_name(), ": invalid field bounds"})
    mask = ((32'hFFFF_FFFF >> (32-width)) << lsb);
    if ((occupied & mask) != 0)
      `uvm_fatal("QSPI_RAL_LAYOUT", {get_name(), ": overlapping fields"})
    occupied |= mask;
    f = uvm_reg_field::type_id::create(field_name);
    f.configure(this, width, lsb, access, is_volatile,
                reset_value, 1, 0, 0);
    if (is_volatile) f.set_compare(UVM_NO_CHECK);
  endfunction

  // Reserved bits are read-only zero; split holes into contiguous fields.
  function void add_reserved();
    int unsigned lsb, width;
    lsb = 0;
    while (lsb < 32) begin
      if (occupied[lsb]) begin
        lsb++;
        continue;
      end
      width = 0;
      while (lsb + width < 32 && !occupied[lsb + width]) width++;
      define_field($sformatf("RESERVED_%0d", lsb), width, lsb, "RO");
      lsb += width;
    end
  endfunction
endclass : qspi_csr_reg
`endif
