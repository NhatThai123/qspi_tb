// A single raw APB transfer; register-specific expectations belong to tests.
class qspi_apb_raw_seq extends qspi_apb_base_seq_t;
  `uvm_object_utils(qspi_apb_raw_seq)
  typedef qspi_apb_item_t apb_item_t;
  bit do_write;
  bit [11:0] address;
  bit [31:0] data;
  bit [3:0] strb;
  bit [2:0] protection;
  int unsigned idle_cycles=0;
  apb_item_t result;

  function new(string name = "qspi_apb_raw_seq");
    super.new(name);
  endfunction

  task body();
    apb_item_t req;
    req = apb_item_t::type_id::create("req");
    start_item(req);
    req.write = do_write;
    req.addr = address;
    req.wdata = do_write ? data : '0;
    req.strb = do_write ? strb : '0;
    req.prot = protection;
    req.idle_cycles = idle_cycles;
    finish_item(req);
    result = req;
  endtask
endclass : qspi_apb_raw_seq
