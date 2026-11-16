// One directed WRITE; no DUT checking in the sequence.
class apb_single_write_seq #(
  int unsigned ADDR_WIDTH = 12,
  int unsigned DATA_WIDTH = 32
) extends apb_base_seq #(ADDR_WIDTH, DATA_WIDTH);
  `uvm_object_param_utils(apb_single_write_seq #(ADDR_WIDTH, DATA_WIDTH))

  typedef apb_trans #(ADDR_WIDTH, DATA_WIDTH) trans_t;
  bit [ADDR_WIDTH-1:0] addr;
  bit [DATA_WIDTH-1:0] data;
  bit [DATA_WIDTH/8-1:0] strb = '1;
  bit [2:0] prot = '0;
  trans_t result;

  function new(string name = "apb_single_write_seq");
    super.new(name);
  endfunction

  virtual task body();
    apb_write(addr, data, result, strb, prot);
  endtask
endclass
