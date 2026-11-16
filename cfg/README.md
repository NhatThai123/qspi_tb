# Environment Configuration (`tb/cfg`)

- `qspi_types_pkg.sv` định nghĩa độ rộng APB và các typedef agent có tham số.
- `qspi_env_cfg.sv` chứa cấu hình agent (`apb_cfg_h`, `flash_cfg_h`), virtual interface, timeout và các knob bật/tắt agent/checker/coverage theo từng mode (mặc định bật PIO, tắt DMA để tránh instantiate component/coverage thừa khi chạy PIO).
- `qspi_configurator.sv` lấy interface do `tb_top` đăng ký rồi bind vào `qspi_env` và `flash_agt` qua `uvm_config_db`. `validate()` kiểm tra đầy đủ interface, timeout, encoding lane/address và tính nhất quán giữa enable agent và enable checker/coverage.

Virtual sequence cấu hình Flash responder cho từng lệnh trước khi trigger; ý định của test âm tính được gửi riêng qua `qspi_cmd_intent` tới scoreboard.

Tại thời điểm `negedge qspi_cs_n`, cả `qspi_monitor` và `qspi_flash_slave` gọi `cfg.snapshot()` để đóng băng cấu hình giải mã/phản hồi cho trọn vẹn frame đang chạy; việc đổi `cfg` cho lệnh kế tiếp không làm biến đổi frame hiện tại. Pha Mode sử dụng `addr_lanes` thống nhất giữa SPI VIP và scoreboard.
