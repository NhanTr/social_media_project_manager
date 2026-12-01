# Bàn giao QA Sprint 5 ngày 01/12/2026

Phạm vi gồm kiểm thử, bản beta cục bộ và tài liệu bàn giao. Các bài kiểm thử
dùng dữ liệu tổng hợp trong PostgreSQL, Redis và MinIO tạm.

| Thẻ | Bằng chứng |
| --- | --- |
| [LC-S5-02](https://trello.com/c/dhz0HI3G) | Luồng qua Gateway và Flutter chạy thành công trên database trống V1–V12. Đã kiểm tra OpenAPI của tám dịch vụ, hai tài khoản gửi ảnh và chat, webhook tái gửi, quyền Plus, hàng đợi moderation và audit. Feed đã tải và giải mã ảnh thực. |
| [LC-S5-03](https://trello.com/c/cSf0BUFK) | APK debug và bản iOS Simulator build từ checkout riêng. Pixel 9 API 35 và iPhone 17 iOS 27.0 cài và mở ứng dụng được. Kiểm tra hai gói đối với cấu hình `.env` và các giá trị bí mật mặc định phía backend đã biết. PostgreSQL đã phục hồi bản ghi thử vào database tách biệt. |
| [LC-S5-04](https://trello.com/c/6ZotZMCL) | [Runbook](../loccoc-demo-handover.md), [Word](../../deliverables/LC-S5-04/LocCoc-Demo-Handover.docx) và Trello cùng phiên bản 2026.11.26.1. Đã kiểm tra liên kết và bố cục hai trang Word. |

- Flutter 3.47.5. Format và analyzer đạt. 209 test unit/widget đạt. Ca E2E
  dùng Gateway được chạy với bộ kiểm thử riêng và đạt.
- Maven `verify checkstyle:check` qua 11 module. 192 test đạt, gồm ca MinIO
  bật bằng `LOCCOC_MEDIA_STORAGE_IT=true`. 17 test quy ước repository và
  kiểm tra cấu hình Compose đạt.
- Kiểm tra hồi quy runner với cấu hình Spring trỏ cổng giả. Trước bản sửa,
  service không khởi động được. Sau bản sửa, toàn bộ luồng chạy trên
  database của runner. Giữ nguyên dữ liệu của môi trường phát triển.
- Android và iOS mới kiểm tra cài đặt và khởi động. Nâng/hạ phiên bản mobile
  cần chạy tiếp theo [checklist beta cục bộ](../loccoc-local-beta.md).
  Staging thực tế được bỏ qua theo quyết định ngày 01/12.
- Người review cần xác nhận walkthrough 15 phút và chạy runbook trên một
  máy mới. CI của PR cần được đối chiếu với đúng commit trên GitHub.
