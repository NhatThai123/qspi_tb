# Checkers & Scoreboards (`tb/chk`)

| File | Chức năng |
|---|---|
| `qspi_apb_contract_chk.sv` | Đối chiếu kết quả APB driver với monitor observation, reset-abort và idle gap. |
| `qspi_apb_csr_sb.sv` | Dự đoán độc lập thanh ghi CSR/LUT tĩnh theo PSTRB và kiểm tra readback/PSLVERR. |
| `qspi_status_chk.sv` | Kiểm tra bất biến `STATUS`, `FIFO_STAT`, `ERR_STAT` và tín hiệu `o_irq`. |
| `qspi_sclk_timing_chk.sv` | Đo tần số/pha `SCLK` và `CS_N` theo `CLK_DIV` và SPI mode (`CPOL/CPHA`). |
| `qspi_flow_sb.sv` | Dự đoán lệnh PIO từ APB request; đối chiếu SPI frame 4-state, số cạnh SCLK, kết thúc frame, FIFO TX/RX và completion/error. |
| `qspi_dma_sb.sv` | Đối chiếu E2E DMA (AXI4 burst/beat/WSTRB/4KB boundary <-> SPI Flash Little-Endian, đồng bộ `DMA_DONE`/`CMD_DONE`, xử lý `SLVERR`/`DECERR` và kiểm tra treo cuối test). |
| `qspi_xip_sb.sv` | Scoreboard XIP (AXI4-Lite AR/R <-> SPI <-> APB CSR): Little-Endian golden oracle, ordering FIFO, reset epoch conservation, `TC_005` disable drain, `TC_033` concurrent APB isolation và `TC_034` mode ownership. |
| `qspi_chk_pkg.sv` | Package tổng hợp toàn bộ checker và scoreboard. |

`qspi_cmd_intent` chỉ truyền ý định kiểm thử âm tính từ sequence trước lúc trigger; scoreboard không bao giờ dùng readback hay `ERR_STAT` từ DUT để tự sửa golden expectation.

`qspi_transaction` cung cấp dữ liệu 4-state (`logic`) trên toàn bộ pha `opcode`/`addr`/`mode_bits`/`data`, tổng số cạnh lấy mẫu `sclk_edges_total`, cờ cắt sớm `aborted_early` và pha kết thúc `end_phase` (`0..5`). `qspi_flow_sb` nối trực tiếp các trường đo được này để bắt lỗi lệch cạnh SCLK, hụt payload, X/Z trên bus SPI và giao dịch treo ở `check_phase`.
