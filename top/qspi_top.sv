`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  import apb_agent_pkg::*;
  import qspi_types_pkg::*;
  import qspi_env_pkg::*;
  import qspi_test_pkg::*;

  clk_rst_irq_if clk_if();
  uvm_event reset_request = new("reset_request");
  apb_if #(QSPI_APB_ADDR_WIDTH, QSPI_APB_DATA_WIDTH) apb(
    .clk(clk_if.clk), .rst_n(clk_if.rst_n));
  axil_if xip(.aclk(clk_if.clk), .aresetn(clk_if.rst_n));
  axi_if dma();
  qspi_if flash();

  apb_sva #(.ADDR_WIDTH(QSPI_APB_ADDR_WIDTH),
                     .DATA_WIDTH(QSPI_APB_DATA_WIDTH)) apb_sva (
    .pclk(clk_if.clk), .presetn(clk_if.rst_n),
    .psel(apb.psel), .penable(apb.penable), .pwrite(apb.pwrite),
    .paddr(apb.paddr), .pwdata(apb.pwdata), .pstrb(apb.pstrb),
    .pprot(apb.pprot), .pready(apb.pready), .pslverr(apb.pslverr)
  );

  dma_axi_sva axi_sva (
    .clk(clk_if.clk), .rst_n(clk_if.rst_n),
    .awaddr(dma.m_awaddr), .awlen(dma.m_awlen), .awsize(dma.m_awsize),
    .awburst(dma.m_awburst), .awvalid(dma.m_awvalid), .awready(dma.m_awready),
    .wdata(dma.m_wdata), .wstrb(dma.m_wstrb), .wlast(dma.m_wlast),
    .wvalid(dma.m_wvalid), .wready(dma.m_wready),
    .bresp(dma.m_bresp), .bvalid(dma.m_bvalid), .bready(dma.m_bready),
    .araddr(dma.m_araddr), .arlen(dma.m_arlen), .arsize(dma.m_arsize),
    .arburst(dma.m_arburst), .arvalid(dma.m_arvalid), .arready(dma.m_arready),
    .rdata(dma.m_rdata), .rresp(dma.m_rresp), .rlast(dma.m_rlast),
    .rvalid(dma.m_rvalid), .rready(dma.m_rready)
  );

  // SVA protocol monitor for AXI4-Lite XIP interface
  axil_sva u_axil_sva (xip);

  // Safe initial parking state for XIP inputs when running non-XIP tests.
  // Using procedural assignment allows the active AXI-Lite master driver to take control.
  initial begin
    xip.araddr  = '0;
    xip.arprot  = '0;
    xip.arvalid = 1'b0;
    xip.rready  = 1'b1;
  end

  // Safe initial parking state for AXI4 DMA slave inputs when running non-DMA tests.
  // Using procedural assignment allows the active AXI4 slave driver to take control.
  initial begin
    dma.m_awready = 1'b0;
    dma.m_wready  = 1'b0;
    dma.m_bresp   = 2'b00;
    dma.m_bvalid  = 1'b0;
    dma.m_arready = 1'b0;
    dma.m_rdata   = '0;
    dma.m_rresp   = 2'b00;
    dma.m_rlast   = 1'b0;
    dma.m_rvalid  = 1'b0;
  end

  top_module dut (
    .clk(clk_if.clk), .rst_n(clk_if.rst_n),
    .psel(apb.psel), .penable(apb.penable), .pwrite(apb.pwrite),
    .paddr(apb.paddr), .pwdata(apb.pwdata), .pstrb(apb.pstrb),
    .pprot(apb.pprot), .prdata(apb.prdata), .pready(apb.pready),
    .pslverr(apb.pslverr),
    .s_araddr(xip.araddr), .s_arprot(xip.arprot),
    .s_arvalid(xip.arvalid), .s_arready(xip.arready),
    .s_rdata(xip.rdata), .s_rresp(xip.rresp),
    .s_rvalid(xip.rvalid), .s_rready(xip.rready),
    .qspi_sclk(flash.qspi_sclk), .qspi_cs_n(flash.qspi_cs_n),
    .qspi_io0(flash.qspi_io0), .qspi_io1(flash.qspi_io1),
    .qspi_io2(flash.qspi_io2), .qspi_io3(flash.qspi_io3),
    .m_awaddr(dma.m_awaddr), .m_awlen(dma.m_awlen),
    .m_awsize(dma.m_awsize), .m_awburst(dma.m_awburst),
    .m_awvalid(dma.m_awvalid), .m_awready(dma.m_awready),
    .m_wdata(dma.m_wdata), .m_wstrb(dma.m_wstrb), .m_wlast(dma.m_wlast),
    .m_wvalid(dma.m_wvalid), .m_wready(dma.m_wready),
    .m_bresp(dma.m_bresp), .m_bvalid(dma.m_bvalid), .m_bready(dma.m_bready),
    .m_araddr(dma.m_araddr), .m_arlen(dma.m_arlen),
    .m_arsize(dma.m_arsize), .m_arburst(dma.m_arburst),
    .m_arvalid(dma.m_arvalid), .m_arready(dma.m_arready),
    .m_rdata(dma.m_rdata), .m_rresp(dma.m_rresp), .m_rlast(dma.m_rlast),
    .m_rvalid(dma.m_rvalid), .m_rready(dma.m_rready), .irq(clk_if.irq)
  );

  initial begin
    clk_if.clk = 1'b0;
    forever #5 clk_if.clk = ~clk_if.clk;
  end

  initial begin
    clk_if.rst_n = 1'b0;
    repeat (5) @(negedge clk_if.clk);
    @(posedge clk_if.clk);
    clk_if.rst_n <= 1'b1;
    forever begin
      reset_request.wait_ptrigger();
      reset_request.reset();
      clk_if.rst_n <= 1'b0;
      repeat (5) @(negedge clk_if.clk);
      @(posedge clk_if.clk);
      clk_if.rst_n <= 1'b1;
    end
  end

  initial begin
    uvm_config_db #(uvm_event)::set(
      null, "*", "reset_request", reset_request);
    uvm_config_db #(qspi_apb_vif_t)::set(
      null, "*", "apb_vif", apb);
    uvm_config_db #(virtual clk_rst_irq_if)::set(
      null, "*", "clk_vif", clk_if);
    uvm_config_db #(virtual qspi_if)::set(
      null, "*", "flash_vif", flash);
    uvm_config_db #(virtual axi_if)::set(
      null, "*", "axi_vif", dma);
    uvm_config_db #(virtual axil_if)::set(
      null, "*", "axil_vif", xip);
    run_test();
  end

endmodule : tb_top
