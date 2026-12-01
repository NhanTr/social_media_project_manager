# Vận hành demo và bàn giao LocCoc

**LC-S5-04 · Phiên bản 2026.11.26.1** · [Thẻ Trello](https://trello.com/c/6ZotZMCL) · [Bản Word](../deliverables/LC-S5-04/LocCoc-Demo-Handover.docx)

Tài liệu dành cho thành viên mới chạy LocCoc trên máy phát triển. Buổi
demo dùng hai tài khoản thường và một tài khoản quản trị. Kiểm thử dùng
dữ liệu tổng hợp và hệ thống cục bộ.

## Khởi động trên máy mới

Cài Git, Java 21, Maven, Flutter 3.47.5, Python 3, OpenSSL và Docker Engine
với Compose v2. Bật Docker. Để chạy ứng dụng, chuẩn bị Android emulator
hoặc iOS Simulator trên macOS. Làm việc từ checkout của repository và
giữ riêng các giá trị cấu hình local.

```sh
cd backend
docker compose config --quiet
docker compose up --build -d
docker compose ps -a
docker compose logs --tail=50 flyway
curl -fsS --retry 45 --retry-delay 2 --retry-connrefused \
  http://localhost:8080/actuator/health
```

Flyway phải thoát với mã 0. Gateway phải báo `UP`. Xem [README](../README.md),
[sơ đồ và ranh giới MVP](architecture/01-mvp-boundaries-and-architecture.md),
[danh mục API](../backend/docs/03-api-catalog.md) và
[quyền sở hữu dịch vụ](../backend/docs/04-service-responsibilities.md).
Các dịch vụ miền phát OpenAPI tại `http://localhost:<service-port>/v3/api-docs`.

```sh
cd ../loccoc_application
flutter pub get
flutter devices
flutter run -d <device-id> --dart-define=APP_ENV=dev
```

Mở hai simulator hoặc dùng hai phiên lần lượt. Android emulator gọi Gateway
qua `10.0.2.2:8080`. Để upload ảnh từ Android, cấu hình
`MINIO_PUBLIC_URL=http://10.0.2.2:9000` cho post-service rồi tạo lại
container đó. iOS Simulator dùng `localhost`. Giữ URL ký nguyên vẹn sau khi cấp.

## Kịch bản demo 15 phút

| Phút | Thao tác | Kết quả quan sát |
| --- | --- | --- |
| 0–3 | Hai tài khoản A và B đăng nhập OTP local và chấp nhận Terms. | Hai hồ sơ độc lập vào được ứng dụng. |
| 3–7 | A đăng ảnh. B kiểm tra feed trước và sau khi chấp nhận lời mời của A. | Ảnh xuất hiện trong feed của B sau khi kết bạn. |
| 7–10 | Mở chat và inbox Flutter với nhãn demo. Gửi lúc offline, kết nối lại, đọc thông báo. | Hàng đợi phát lại một lần trong demo. Badge giảm sau khi đọc. |
| 10–13 | Trình bày kết quả payment và AI từ runner kiểm thử đã chạy trước buổi demo. | Tài khoản kiểm thử Free bị chặn AI. Khi webhook hợp lệ, Plus được cấp và AI mock chạy. |
| 13–15 | B gửi report qua API. Admin đăng nhập và xử lý HIDE_POST. | User thường nhận 403 khi mở hàng đợi admin. Bài bị ẩn và audit lưu quyết định. |

Chuẩn bị simulator và ảnh tổng hợp trước buổi demo. Chạy runner bên dưới
để lấy kết quả payment. Runner tự mở HTTPS, gửi form với tài khoản tạm và
dọn dữ liệu sau khi chạy. Tài khoản A và B vẫn dùng môi trường Compose.
Xem endpoint và payload tại [moderation](../backend/docs/contracts/lc-s4-04-moderation.md)
và [payment sandbox](../backend/docs/contracts/lc-s4-01-02-subscription-payment.md).

### Chuẩn bị thao tác moderation

Các đường dẫn dưới đây đi qua Gateway tại `http://localhost:8080`. Chuẩn bị
sẵn request trong công cụ gọi API, giữ token trong phiên hiện tại và bỏ token
khỏi log hoặc ảnh chụp. Dùng tài khoản demo đã chấp nhận Terms.

| Người dùng | Request | Dữ liệu và kết quả |
| --- | --- | --- |
| B | `POST /api/v1/auth/phone/send-otp`, sau đó `POST /api/v1/auth/phone/verify-otp` | Gửi `phoneNumber` của B rồi gửi thêm `otp` lấy từ phản hồi local. Lưu `accessToken` của B. |
| B | `GET /api/v1/feed` | Dùng Bearer token của B. Lấy `id` của bài demo trong `items`. |
| B | `POST /api/v1/reports` | Gửi `reportedPostId` và `reason`. Ghi lại `id` của report. |
| B | `GET /api/v1/admin/reports/queue` | Xác nhận HTTP 403. |
| Admin | `POST /api/v1/admin/auth/login` | Gửi `username` và `password` từ cấu hình Compose local của moderation rồi dùng Bearer token admin trả về. |
| Admin | `POST /api/v1/admin/reports/{id}/resolve` | Gửi `action: HIDE_POST` và `resolutionNote` cho report vừa tạo. |
| Admin và B | `GET /api/v1/admin/reports/{id}/audit` và `GET /api/v1/posts/{postId}` | Admin thấy quyết định được áp dụng. B nhận HTTP 404 khi mở bài đã ẩn. |

## Kiểm thử và khôi phục

Chạy các lệnh dưới đây từ thư mục gốc của repository.

```sh
(cd backend && mvn -B clean verify)
docker build -t loccoc-minio:7aac2a2c5b7c -f backend/Dockerfile.minio backend
(cd loccoc_application && flutter pub get)
python3 scripts/check_backend_closeout.py --with-flutter
```

Runner khởi động PostgreSQL, Redis và MinIO riêng, rồi dọn containers và dữ
liệu kiểm thử khi kết thúc. Nó kiểm tra OpenAPI đang phục vụ, OTP/Terms,
kết bạn, upload/feed, chat/inbox, payment/AI, report/audit và quy trình
PostgreSQL dump/restore. Job migration trong [CI](../.github/workflows/ci.yml)
chạy Flyway migrate và validate trên database trống.

Khi sự cố xảy ra, dùng `docker compose ps -a`, health endpoint và
`docker compose logs --tail=100 <service>`. Tìm cùng `X-Request-Id`
qua Gateway và dịch vụ đích. OTP thiếu thường do cấu hình
`OTP_EXPOSE_CODE` hoặc Redis. Upload lỗi thường do hostname của URL
presigned. Checkout lỗi TLS cần kiểm tra hostname, trust chain và
`SANDBOX_CHECKOUT_BASE_URL`.

Trước khi đổi phiên bản, ghi lại commit hoặc image tag, migration hiện hành
và vị trí backup. Dùng `pg_dump -Fc` cho PostgreSQL và sao lưu object storage
riêng. Khi cần phục hồi, dùng `pg_restore --exit-on-error` vào database
trống biệt lập, đối chiếu bản ghi và media rồi smoke test. Chỉ quay lại
image cũ khi nó tương thích với schema hiện tại. Giữ các volume hiện có
khi dừng hoặc tạo lại service. Chi tiết tại
[runbook bảo mật và retention](../backend/docs/contracts/lc-s5-01-security.md).

Với PostgreSQL demo chạy trong Compose, có thể tạo file dump và phục hồi
vào một database mới trên cùng instance để kiểm tra quyền và dữ liệu đã lưu.
Chạy từ `backend/` khi không có thao tác ghi đang diễn ra.

```sh
umask 077
backup_dir=$(mktemp -d)
restore_db="loccoc_restore_$(date +%s)"
docker compose exec -T postgres pg_dump -U postgres -Fc social_media_ai_db \
  > "$backup_dir/loccoc.dump"
docker compose exec -T postgres createdb -U postgres "$restore_db"
docker compose exec -T postgres pg_restore -U postgres --exit-on-error \
  -d "$restore_db" < "$backup_dir/loccoc.dump"
docker compose exec -T postgres psql -U postgres -d "$restore_db" \
  -c 'SELECT count(*) FROM reports;'
```

Khi phục hồi trên instance mới, chuẩn bị các role của dịch vụ từ cấu hình
triển khai trước khi chạy restore để giữ ownership và grants. Lưu bản sao
object storage vào thư mục hoặc bucket độc lập bằng công cụ tương thích S3.
Khôi phục thử sang bucket khác rồi so sánh key, kích thước và checksum của
ảnh mẫu trước khi trỏ ứng dụng sang dữ liệu đã phục hồi.

## Giới hạn và backlog

OTP hiển thị trong local khi bật cờ dev. Google Sign-In cần OAuth client ID
phù hợp cho backend và nền tảng mobile. Push và AI dùng mock. Chat và inbox
Flutter dùng dữ liệu mô phỏng, còn hợp đồng backend được kiểm thử riêng.
Checkout dùng sandbox cục bộ và yêu cầu TLS cùng signing secret riêng.
Tài khoản admin local lấy từ cấu hình backend. Giữ JWT, internal key,
admin password và webhook secret ngoài cấu hình Flutter.

Backlog sau MVP gồm Flutter HTTP/STOMP cho chat và inbox, SMS/push
production, AI provider thật, tích hợp billing thật, tách schema theo
dịch vụ và diễn tập khôi phục object storage. Xem
[hướng dẫn beta cục bộ](loccoc-local-beta.md) cho LC-S5-03.
