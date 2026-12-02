# Bài làm DevOps – ShopLite

Họ tên: Trần Đức Anh
Mã sinh viên: N24DTCN003
Lớp: CNTT1
Repository: https://github.com/personal3103/CNTT1_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [X] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `db` không khởi động được do thiếu mật khẩu (`Database is uninitialized and superuser password is not specified` trong `docker compose logs db`) | `junior/docker-compose.yml` dùng `${POSTGRES_PASSWORD}` nhưng `junior/.env.example` chỉ khai báo `DB_PASSWORD` | Sửa `POSTGRES_PASSWORD: ${DB_PASSWORD}` trong `junior/docker-compose.yml` | `cp junior/.env.example junior/.env && docker compose -f junior/docker-compose.yml up -d db && docker compose -f junior/docker-compose.yml ps` |
| 2 | `app` lỗi kết nối CSDL khi khởi động (`UnknownHostException: postgres` trong `docker compose logs app`) | `app.environment` cấu hình `DB_HOST: postgres`, trong khi tên dịch vụ PostgreSQL trong compose là `db` | Đổi `DB_HOST: db` trong `junior/docker-compose.yml` | `curl -s http://localhost:8080/actuator/health` trả `"status":"UP"` và `"db":{"status":"UP"` |
| 3 | `proxy` crash khi khởi động (`"server" directive is not allowed here in /etc/nginx/nginx.conf:1` trong `docker compose logs proxy`) | Mount `./nginx/default.conf` đè lên `/etc/nginx/nginx.conf` (tệp chính thiếu block `events`/`http`) | Đổi đường dẫn mount đích thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro` | `docker compose -f junior/docker-compose.yml ps` cho thấy `proxy` trạng thái `Up` |
| 4 | `proxy` lỗi upstream (`host not found in upstream "shop-app"` trong `docker compose logs proxy` hoặc trả 502) | `junior/nginx/default.conf` cấu hình `proxy_pass http://shop-app:8080;`, sai với tên dịch vụ `app` | Sửa thành `proxy_pass http://app:8080;` trong `junior/nginx/default.conf` | `curl -i http://localhost:8080/api/products` trả HTTP `200` |
| 5 | `app` có thể kết nối trước khi PostgreSQL sẵn sàng trên volume trống và thiếu trạng thái `healthy`; mở rộng bảo mật/tài nguyên | `depends_on` mặc định chỉ chờ container `db` start; thiếu `healthcheck`, `restart: unless-stopped` và giới hạn RAM | Thêm `healthcheck` cho `db` (`pg_isready -U $$POSTGRES_USER -d $$POSTGRES_DB`) và `app` (`wget -qO- http://localhost:8080/actuator/health`), `depends_on` theo `condition: service_healthy`, `restart: unless-stopped` cho cả 3 dịch vụ, chỉ `proxy` mở cổng `8080:80`, và `deploy.resources.limits.memory: 512m` cho `app` | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d --build` rồi `docker inspect --format '{{.State.Health.Status}} restarts={{.RestartCount}} mem={{.HostConfig.Memory}}' shoplite-km-app-1` (`healthy restarts=0 mem=536870912`) |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Trigger sai loại ref**: đổi `on.push.branches: ['release-*']` thành `on.push.tags: ['release-*']` để workflow kích hoạt khi push tag `release-*`.
2. **Thiếu quyền ghi GHCR**: bổ sung `permissions: contents: read, packages: write` để `docker/login-action` và `docker/build-push-action` đẩy được image lên `ghcr.io`.
3. **Sai phiên bản Java**: đổi `java-version: '11'` thành `'17'` để khớp toolchain JDK 17 của Spring Boot 3.3.5.
4. **Sai thư mục chạy Gradle**: bổ sung `working-directory: app` cho job `test`, `chmod +x gradlew` và `gradle/actions/setup-gradle@v4` để chạy `./gradlew test` thành công và cache Gradle.
5. **Sai Docker build context**: sửa `context: .` thành `context: ./app` và `file: ./app/Dockerfile`.
6. **Chuẩn hoá chữ thường tên owner GHCR**: ép `github.repository_owner` về chữ thường bằng `tr '[:upper:]' '[:lower:]'` trước khi gắn tag `ghcr.io/<owner>/shoplite-km:...`.
7. **Nâng cao (Junior+)**: tách job `test` và job `image` (`needs: test`) để chỉ đẩy image khi test xanh; đẩy kèm tag `latest`; truyền `build-args: APP_VERSION=${{ github.ref_name }}` (kết hợp `ARG APP_VERSION=dev` / `ENV APP_VERSION=${APP_VERSION}` trong `app/Dockerfile`) để `/api/version` trả đúng tên tag phát hành.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Phân tích nguyên nhân các lỗi trong `junior/docker-compose.yml`, `junior/nginx/default.conf` và cách xử lý để `app` không bị restart khi chạy lần đầu trên volume trống | Liệt kê 5 lỗi (`POSTGRES_PASSWORD` vs `DB_PASSWORD`, `DB_HOST`, mount `/etc/nginx/nginx.conf`, `proxy_pass shop-app`, thiếu `healthcheck` + `service_healthy`) và đề xuất cấu hình `depends_on` theo `condition: service_healthy`, `restart: unless-stopped`, giới hạn RAM `512m` | **Giữ** toàn bộ cấu trúc, **kiểm chứng lại** bằng `docker compose -f junior/docker-compose.yml down -v && up -d --build` và `docker inspect` thấy `db` và `app` đều `healthy`, `RestartCount=0`, `Memory=536870912` |
| 2 | Chẩn đoán lỗi `.github/workflows/release.yml` và cách đạt thêm tiêu chí nâng cao (test xanh mới push, tag `latest`, `/api/version` đúng tên tag) | Sửa trigger sang `tags: ['release-*']`, thêm `permissions`, `java-version: '17'`, `working-directory: app`, `context: ./app`, tách `test` → `image` (`needs: test`), thêm `APP_VERSION=${{ github.ref_name }}` | **Giữ** và bổ sung `docker/setup-buildx-action@v3` + bước ép chữ thường `github.repository_owner` để tránh lỗi buildx/tên image viết hoa trên GHCR; kiểm chứng trực tiếp bằng tag `release-1` trên GitHub Actions |
| 3 | Giải thích lỗi GitHub Codespaces không tạo được container (`NO_PUBKEY 62D54FD4003F6525` từ `dl.yarnpkg.com`) | Giải thích lỗi GPG key hết hạn trong base image `mcr.microsoft.com/devcontainers/java:1-17-bookworm` khi cài feature `docker-in-docker:2` và đề xuất chạy kiểm chứng bằng Docker engine cục bộ (Kiri `27.5.1`) thay vì sửa `.devcontainer/` | **Giữ** hướng chạy bằng Docker cục bộ, **loại bỏ** mọi phương án sửa `.devcontainer/devcontainer.json` vì vi phạm quy ước không sửa `.devcontainer` của đề |
