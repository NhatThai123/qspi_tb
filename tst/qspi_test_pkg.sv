package qspi_test_pkg;
  timeunit 1ns;
  timeprecision 1ps;
  import uvm_pkg::*;
  import apb_agent_pkg::*;
  import qspi_types_pkg::*;
  import qspi_agent_pkg::*;
  import qspi_cfg_pkg::*;
  import qspi_ral_pkg::*;
  import qspi_chk_pkg::*;
  import qspi_cov_pkg::*;
  import qspi_env_pkg::*;
  import qspi_vseq_pkg::*;

  `include "uvm_macros.svh"

  // One reusable base and scenario runners.
  `include "tb/tst/qspi_base_test.sv"
  `include "tb/tst/qspi_pio_test.sv"
  `include "tb/tst/qspi_dma_test.sv"
  `include "tb/tst/qspi_xip_test.sv"
  `include "tb/tst/qspi_xip_vplan_test.sv"
endpackage : qspi_test_pkg
