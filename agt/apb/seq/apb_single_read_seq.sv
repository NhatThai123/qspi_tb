// One directed READ; no DUT checking in the sequence.
class apb_single_read_seq #(
  int unsigned ADDR_WIDTH = 12,
  int unsigned DATA_WIDTH = 32
) extends apb_base_seq #(ADDR_WIDTH, DATA_WIDTH);
  `uvm_object_param_utils(apb_single_read_seq #(ADDR_WIDTH, DATA_WIDTH))

  typedef apb_trans #(ADDR_WIDTH, DATA_WIDTH) trans_t;
  bit [ADDR_WIDTH-1:0] addr;
  bit [2:0] prot = '0;
  trans_t result;

  function new(string name = "apb_single_read_seq");
    super.new(name);
  endfunction

  virtual task body();
    apb_read(addr, result, prot);
  endtask
endclass
