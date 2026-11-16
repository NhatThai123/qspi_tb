# Functional Coverage (`tb/cov`)

- `qspi_apb_cov`, `qspi_reg_cov` và `qspi_irq_cov` lấy mẫu giao dịch từ APB monitor.
- `qspi_spi_cov` lấy mẫu frame vật lý do `qspi_monitor` phát khi hệ thống không ở trạng thái reset.
- `qspi_pio_cov` chỉ lấy mẫu các kết quả `qspi_pio_result_item` đã vượt qua kiểm tra của `qspi_flow_sb` (`checked_ok == 1`), đảm bảo giao dịch mismatch không làm tăng coverage giả tạo.
- `qspi_dma_cov` lấy mẫu cấu hình DMA từ APB và thuộc tính burst/beat/backpressure/response thực tế từ AXI monitor (chỉ được tạo khi `enable_dma_cov == 1`).

Các subscriber hoàn toàn thụ động: không lái tín hiệu và không sửa đổi transaction được publish. Coverage của `qspi_spi_cov` phản ánh giá trị báo cáo trong `qspi_transaction`; việc xác nhận đúng/sai thuộc về các scoreboard và SVA trong `tb/chk` và `sva/`.
