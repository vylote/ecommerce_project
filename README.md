# Ecommerce Marketplace

Sàn thương mại điện tử nhiều gian hàng. Người mua đặt hàng và theo dõi giao dịch. Người bán quản lý sản phẩm, tồn kho và đơn hàng của shop. Quản trị viên quản lý danh mục, phân quyền và hoa hồng.

## Tính năng

- **Người mua** — tìm và lọc sản phẩm, chọn biến thể, quản lý giỏ hàng và địa chỉ, đặt hàng theo từng shop, theo dõi đơn và đánh giá từng sản phẩm đã mua.
- **Người bán** — đăng ký gian hàng, đăng sản phẩm và ảnh, quản lý biến thể và tồn kho, xác nhận đơn, bàn giao hàng và theo dõi doanh số.
- **Quản trị viên** — quản lý tài khoản, vai trò, quyền, gian hàng, danh mục, thông số sản phẩm và cấu hình hoa hồng.
- **Thanh toán** — COD và chuyển khoản ngân hàng trong luồng checkout. Profile phát triển có tích hợp thử nghiệm Zalopay Sandbox và tự hủy đơn Zalopay chưa thanh toán khi hết hạn.
- **Tư vấn và hỗ trợ** — một ô tìm kiếm cho cả từ khóa như `tai nghe` và nhu cầu như `điện thoại dưới 5m`. Tư vấn dùng catalog để kiểm tra giá và tồn kho theo biến thể. Cửa sổ **Chat** ở góc dưới bên phải có câu hỏi gợi ý riêng cho người mua, người bán và Admin.
- **Thông báo** — cập nhật sự kiện đơn hàng qua RabbitMQ và Socket.IO.

## Cấu trúc dự án

- [`apps/api`](apps/api) — Java 21, Spring Boot, Spring Security, Spring Data JPA và Maven.
- [`apps/web`](apps/web) — React, Vite, Redux Toolkit, React Router, Tailwind CSS và daisyUI. Giao diện hỗ trợ tiếng Việt và tiếng Anh.
- [`apps/realtime-gateway`](apps/realtime-gateway) — Node.js, Express và Socket.IO. Gateway nhận sự kiện từ RabbitMQ và gửi thông báo tới trình duyệt.
- [`docker-compose.yml`](docker-compose.yml) — MySQL 8, Redis 7 và RabbitMQ. Ảnh tải lên của sản phẩm được lưu qua Cloudinary.

## Chạy local

Cần **JDK 21**, **Node.js 22.12 trở lên**, npm và **Docker Compose v2**. Chạy các lệnh từ thư mục gốc của repo. Các ví dụ lệnh shell dùng Bash hoặc Git Bash trên Windows.

### 1. Tạo file môi trường

Tạo `.env` ở thư mục gốc và điền giá trị theo môi trường máy bạn. Mẫu dưới đây dùng các giá trị ví dụ. Thay cả ba dòng `REPLACE_...` trước khi chạy.

```dotenv
SPRING_PROFILES_ACTIVE=dev

DB_NAME=ecommerce_db
DB_URL='jdbc:mysql://127.0.0.1:3306/ecommerce_db?allowPublicKeyRetrieval=true&sslMode=DISABLED'
DB_USERNAME=ecommerce
DB_PASSWORD=REPLACE_DB_PASSWORD
MYSQL_ROOT_PASSWORD=REPLACE_ROOT_PASSWORD

REDIS_HOST=127.0.0.1
REDIS_PORT=6379

RABBITMQ_HOST=127.0.0.1
RABBITMQ_PORT=5672
RABBITMQ_USERNAME=guest
RABBITMQ_PASSWORD=guest
RABBITMQ_VHOST=/

SPRING_MAIL_PORT=587
SMTP_AUTH_ENABLED=false
SMTP_STARTTLS_ENABLED=false

JWT_SECRET=REPLACE_WITH_RANDOM_SECRET_OF_AT_LEAST_64_BYTES
```

Giữ `DB_NAME` khớp tên database trong `DB_URL`. Nếu đang dùng lại MySQL volume, điền thông tin đăng nhập hiện tại. Docker dùng `DB_USERNAME` và `DB_PASSWORD` để khởi tạo tài khoản khi volume còn trống. Giữ `.env` và giá trị bí mật tại máy hoặc trong bộ quản lý secret của môi trường chạy.

### 2. Khởi động hạ tầng và API

```bash
docker compose up -d
docker compose ps
```

Chờ MySQL sẵn sàng. Trong IntelliJ, mở [`apps/api/pom.xml`](apps/api/pom.xml) dưới dạng Maven module và chạy lớp `EcommerceApplication` bằng JDK 21. Trong **Run → Edit Configurations**, đặt working directory thành `$PROJECT_DIR$/apps/api` và nạp `.env` ở thư mục gốc vào **Environment variables**.

Với Bash, có thể chạy bằng Maven Wrapper thay cho IntelliJ:

```bash
set -a
. ./.env
set +a
npm run dev:api
```

API dùng cổng `8080` với tiền tố `/api/v1`. Mở [Swagger UI](http://localhost:8080/api/v1/swagger-ui/index.html) để xem endpoint.

### 3. Khởi tạo dữ liệu cho database mới

Đợi API profile `dev` tạo schema bằng Hibernate. Với database local mới và schema vừa tạo, nạp SQL khởi tạo tài khoản, vai trò và các changelog của repo. Chạy bước này một lần trên database mới. Với database đã có dữ liệu, chỉ áp dụng các changelog còn thiếu.

```bash
db_dir=apps/api/src/main/resources/db/migration

mysql_local() {
  docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysql --default-character-set=utf8mb4 -u "$MYSQL_USER" "$MYSQL_DATABASE"'
}

(
  set -e
  mysql_local < "$db_dir/init-auth-data.sql"
  while IFS= read -r script; do
    mysql_local < "$script"
  done < <(git ls-files "$db_dir/V*.sql" | LC_ALL=C sort)
)
```

[Xem các script dữ liệu mẫu](apps/api/src/main/resources/db) để bổ sung danh mục, thuộc tính, gian hàng và sản phẩm cho môi trường demo. Một số script có `TRUNCATE`. Đọc nội dung trước khi chạy và dành các script đó cho database demo riêng.

### 4. Chạy gateway và web

```bash
npm --prefix apps/realtime-gateway ci
npm --prefix apps/web ci
```

Mở hai terminal tại thư mục gốc:

```bash
npm run dev:realtime
npm run dev:web
```

Chạy mỗi lệnh trong một terminal riêng. Mở [web tại localhost:5173](http://localhost:5173). Gateway dùng cổng `3000`. Vite và gateway cùng đọc `.env` ở thư mục gốc. Nếu chạy ở cổng hoặc host khác, đặt `VITE_API_URL` và `VITE_NOTIFICATION_URL` tương ứng.

## Cấu hình tích hợp

- **SMTP và Google Sign-In** — điền `SPRING_MAIL_HOST`, `SPRING_MAIL_PORT`, `SPRING_MAIL_USERNAME`, `SPRING_MAIL_PASSWORD`, `SMTP_AUTH_ENABLED` và `SMTP_STARTTLS_ENABLED` để gửi OTP đăng ký. Đặt `VITE_GOOGLE_CLIENT_ID` theo cấu hình OAuth của bạn để bật nút đăng nhập Google.
- **Cloudinary** — đặt `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` và `CLOUDINARY_API_SECRET` ở backend để tải ảnh lên.
- **Gemini** — đặt `GEMINI_API_KEY` ở backend để bật phần hiểu nhu cầu và đối chiếu thông số. Có thể chọn model qua `GEMINI_PRODUCT_ADVICE_MODEL`. Khi thiếu key hoặc dịch vụ gặp lỗi, tư vấn dùng bộ nhận diện theo quy tắc cho các câu hỏi cơ bản. FAQ theo vai trò dùng câu trả lời định sẵn và tra cấu hình hoa hồng theo quyền hiện có.
- **Zalopay Sandbox** — dùng profile `dev` và cấu hình `ZALOPAY_APP_ID`, `ZALOPAY_KEY1`, `ZALOPAY_KEY2`, `ZALOPAY_CALLBACK_URL` và `ZALOPAY_REDIRECT_URL`. Callback cần URL HTTPS để Zalopay truy cập. Cấu hình thời gian chờ thanh toán trong `app.order.expiration-ttl-ms`. [Cấu hình dev](apps/api/src/main/resources/application-dev.yml) · [Luồng thanh toán](apps/api/src/main/java/com/vlt/ecommerce/web/rest/PaymentController.java)

## Xem nhanh

- Nhập **tai nghe** để tìm theo từ khóa hoặc **tai nghe dưới 500k** để mở tư vấn. Kết quả lấy từ dữ liệu có trong catalog của môi trường đang chạy.
- Mở **Chat** ở góc dưới bên phải. Người mua có thể hỏi cách mở shop và phương thức thanh toán. Người bán có thể hỏi cách đăng sản phẩm và xử lý đơn. Admin có thể hỏi về tích hợp Zalopay.
- Đặt hàng từ giỏ có nhiều gian hàng để thấy hệ thống tạo đơn riêng cho từng shop. Mở **Đơn mua** để xem trạng thái và chi tiết đơn.

## Demo giao diện

Hai GIF được ghi trực tiếp từ ứng dụng đang chạy với dữ liệu demo.

### Tìm kiếm và lọc theo giá

Tìm `tai nghe` rồi đặt giá tối đa 420.000đ để thu hẹp kết quả.

![Demo tìm tai nghe và lọc sản phẩm đến 420.000đ](docs/images/demo-search-filter.gif)

### Chọn biến thể sản phẩm

Mở Sony WH-CH500, xem biến thể Outlet đã hết hàng, chọn biến thể Tiêu chuẩn để thấy giá và tồn kho tương ứng, rồi tăng số lượng.

![Demo chọn biến thể Sony WH-CH500 và đổi số lượng](docs/images/demo-product-variant.gif)

Ảnh sản phẩm trong hai GIF lấy từ Wikimedia Commons. [Tai nghe có mic — Richard Wheeler](https://commons.wikimedia.org/wiki/File:Headphones_with_Microphone.jpg) và [Bose QC25 — Florian Fuchs](https://commons.wikimedia.org/wiki/File:Bose_QuietComfort_25_Acoustic_Noise_Cancelling_Headphones_with_Carry_Case.jpg) dùng [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). [Sony WH-CH500 — Raimond Spekking](https://commons.wikimedia.org/wiki/File:Sony_WH-CH500-40869.jpg) và [Sony WI-XB400 — Jacek Halicki](https://commons.wikimedia.org/wiki/File:2023_S%C5%82uchawki_Sony_WI-XB400_%283%29.jpg) dùng [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Ảnh được đổi kích thước để hiển thị trong ứng dụng và GIF.

### Tổng quan người bán

![Dashboard người bán và thống kê đơn hàng](docs/images/seller_dashboard.png)
