// Project specialization of the reusable APB UVC. Agents never import this.
package qspi_types_pkg;
  timeunit 1ns;
  timeprecision 1ps;
  import apb_agent_pkg::*;
  localparam int unsigned QSPI_APB_ADDR_WIDTH = 12;
  localparam int unsigned QSPI_APB_DATA_WIDTH = 32;
  localparam int unsigned QSPI_APB_STRB_WIDTH = QSPI_APB_DATA_WIDTH / 8;

  typedef apb_trans #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) qspi_apb_item_t;
  typedef apb_cfg #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) qspi_apb_cfg_t;
  typedef apb_agent #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) qspi_apb_agent_t;
  typedef apb_base_seq #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) qspi_apb_base_seq_t;
  typedef virtual apb_if #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) qspi_apb_vif_t;
endpackage : qspi_types_pkg
