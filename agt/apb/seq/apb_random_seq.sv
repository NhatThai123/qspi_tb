// Random APB traffic; the test supplies address range and policy.
class apb_random_seq #(
  int unsigned ADDR_WIDTH = 12,
  int unsigned DATA_WIDTH = 32
) extends apb_base_seq #(ADDR_WIDTH, DATA_WIDTH);
  `uvm_object_param_utils(apb_random_seq #(ADDR_WIDTH, DATA_WIDTH))

  typedef apb_trans #(ADDR_WIDTH, DATA_WIDTH) trans_t;

  int unsigned num_items = 100;
  bit [ADDR_WIDTH-1:0] min_addr = '0;
  bit [ADDR_WIDTH-1:0] max_addr = '1;
  bit allow_read = 1'b1;
  bit allow_write = 1'b1;
  bit aligned_only = 1'b0;
  bit full_strobe_only = 1'b0;
  // Stimulus policy; APB transactions themselves do not impose this bound.
  int unsigned max_idle_cycles = 16;
  // Final driver-owned sequence result; the monitor publishes an independent
  // observation of sampled bus activity through its analysis port.
  trans_t last_result;

  function new(string name = "apb_random_seq");
    super.new(name);
  endfunction

  virtual task body();
    trans_t req;
    bit [ADDR_WIDTH-1:0] range_min, range_max;
    bit run_read, run_write, need_alignment, need_full_strobe;

    range_min = min_addr;
    range_max = max_addr;
    run_read = allow_read;
    run_write = allow_write;
    need_alignment = aligned_only;
    need_full_strobe = full_strobe_only;

    if (!allow_read && !allow_write)
      `uvm_fatal("APB_RAND_CFG", "At least READ or WRITE must be enabled")
    if (min_addr > max_addr)
      `uvm_fatal("APB_RAND_CFG", "min_addr must not exceed max_addr")

    for (int unsigned i = 0; i < num_items; i++) begin
      req = trans_t::type_id::create($sformatf("random_req_%0d", i));
      start_item(req);

      if (!req.randomize() with {
          addr >= local::range_min;
          addr <= local::range_max;
          idle_cycles <= local::max_idle_cycles;
          if (!local::run_read)  write == 1'b1;
          if (!local::run_write) write == 1'b0;
          if (local::need_alignment) (addr % (DATA_WIDTH / 8)) == 0;
          if (local::need_full_strobe && write) strb == '1;
          if (!write) wdata == '0;
      })
        `uvm_fatal("APB_RAND", $sformatf(
          "Unable to randomize APB transaction %0d (range=%0h..%0h)",
          i, min_addr, max_addr))

      finish_item(req);
      last_result = req;
    end
  endtask
endclass
