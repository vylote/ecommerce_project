-- MySQL 8. Chạy toàn bộ script trong một schema báo cáo trống.

-- 4.1. Tạo 10 bảng theo thứ tự phụ thuộc khóa ngoại.

CREATE TABLE `users` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `avatar_url` varchar(500) DEFAULT NULL,
  `created_at` datetime(6) NOT NULL,
  `email` varchar(100) NOT NULL,
  `full_name` varchar(30) NOT NULL,
  `is_active` bit(1) NOT NULL,
  `password` varchar(255) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `updated_at` datetime(6) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_users_email` (`email`),
  UNIQUE KEY `uk_users_phone` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `addresses` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `detail` varchar(500) NOT NULL,
  `district` varchar(100) NOT NULL,
  `full_name` varchar(150) NOT NULL,
  `is_default` bit(1) NOT NULL,
  `phone` varchar(20) NOT NULL,
  `province` varchar(100) NOT NULL,
  `ward` varchar(100) NOT NULL,
  `user_id` bigint NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_addresses_user_id` (`user_id`),
  CONSTRAINT `fk_addresses_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `shops` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `address` text,
  `created_at` datetime(6) NOT NULL,
  `description` text,
  `is_active` bit(1) NOT NULL,
  `logo_url` varchar(500) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `rating` double NOT NULL,
  `seller_id` bigint NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_shops_seller_id` (`seller_id`),
  CONSTRAINT `fk_shops_seller` FOREIGN KEY (`seller_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `categories` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `image_url` varchar(500) DEFAULT NULL,
  `is_active` bit(1) NOT NULL,
  `name` varchar(150) NOT NULL,
  `slug` varchar(150) NOT NULL,
  `version` bigint NOT NULL,
  `parent_id` bigint DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_categories_slug` (`slug`),
  KEY `idx_categories_parent_id` (`parent_id`),
  CONSTRAINT `fk_categories_parent` FOREIGN KEY (`parent_id`) REFERENCES `categories` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `products` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `average_rating` double NOT NULL,
  `created_at` datetime(6) NOT NULL,
  `description` text,
  `name` varchar(200) NOT NULL,
  `price` decimal(15,2) NOT NULL,
  `review_count` int NOT NULL,
  `sold_count` int NOT NULL,
  `status` enum('ACTIVE','DELETED','INACTIVE') NOT NULL,
  `stock_quantity` int NOT NULL,
  `updated_at` datetime(6) NOT NULL,
  `version` bigint NOT NULL,
  `category_id` bigint NOT NULL,
  `shop_id` bigint NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_products_category_id` (`category_id`),
  KEY `idx_products_shop_id` (`shop_id`),
  CONSTRAINT `fk_products_shop` FOREIGN KEY (`shop_id`) REFERENCES `shops` (`id`),
  CONSTRAINT `fk_products_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `specific_products` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `created_at` datetime(6) NOT NULL,
  `image_url` varchar(500) DEFAULT NULL,
  `is_active` bit(1) NOT NULL,
  `name` varchar(255) NOT NULL,
  `price` decimal(15,2) NOT NULL,
  `sku` varchar(100) NOT NULL,
  `stock_quantity` int NOT NULL,
  `updated_at` datetime(6) NOT NULL,
  `product_id` bigint NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_specific_products_sku` (`sku`),
  KEY `idx_specific_products_product_id` (`product_id`),
  CONSTRAINT `fk_specific_products_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `cart_items` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `added_at` datetime(6) NOT NULL,
  `quantity` int NOT NULL,
  `buyer_id` bigint NOT NULL,
  `product_id` bigint NOT NULL,
  `specific_product_id` bigint DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_cart_items_product_id` (`product_id`),
  KEY `idx_cart_items_buyer_id` (`buyer_id`),
  KEY `idx_cart_items_specific_product_id` (`specific_product_id`),
  CONSTRAINT `fk_cart_items_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`),
  CONSTRAINT `fk_cart_items_specific_product` FOREIGN KEY (`specific_product_id`) REFERENCES `specific_products` (`id`),
  CONSTRAINT `fk_cart_items_buyer` FOREIGN KEY (`buyer_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `orders` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `address_snapshot` text NOT NULL,
  `created_at` datetime(6) NOT NULL,
  `idempotency_key` varchar(100) DEFAULT NULL,
  `note` varchar(500) DEFAULT NULL,
  `status` enum('CANCELLED','COMPLETED','CONFIRMED','PENDING','SHIPPING') NOT NULL,
  `total_amount` decimal(15,2) NOT NULL,
  `updated_at` datetime(6) NOT NULL,
  `buyer_id` bigint NOT NULL,
  `shop_id` bigint NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_orders_idempotency_key` (`idempotency_key`),
  KEY `idx_orders_buyer_id` (`buyer_id`),
  KEY `idx_orders_shop_id` (`shop_id`),
  CONSTRAINT `fk_orders_shop` FOREIGN KEY (`shop_id`) REFERENCES `shops` (`id`),
  CONSTRAINT `fk_orders_buyer` FOREIGN KEY (`buyer_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `order_items` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `product_image_url` varchar(500) DEFAULT NULL,
  `product_name` varchar(500) NOT NULL,
  `product_price` decimal(15,2) NOT NULL,
  `quantity` int NOT NULL,
  `total_price` decimal(15,2) NOT NULL,
  `order_id` bigint NOT NULL,
  `product_id` bigint NOT NULL,
  `shop_id` bigint NOT NULL,
  `specific_product_id` bigint DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_order_items_order_id` (`order_id`),
  KEY `idx_order_items_product_id` (`product_id`),
  KEY `idx_order_items_shop_id` (`shop_id`),
  KEY `idx_order_items_specific_product_id` (`specific_product_id`),
  CONSTRAINT `fk_order_items_shop` FOREIGN KEY (`shop_id`) REFERENCES `shops` (`id`),
  CONSTRAINT `fk_order_items_specific_product` FOREIGN KEY (`specific_product_id`) REFERENCES `specific_products` (`id`),
  CONSTRAINT `fk_order_items_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `fk_order_items_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `payments` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `amount` decimal(15,2) NOT NULL,
  `method` enum('BANK_TRANSFER','COD','MOCK_ONLINE','ZALOPAY') NOT NULL,
  `paid_at` datetime(6) DEFAULT NULL,
  `status` enum('FAILED','PAID','PENDING','REFUNDED') NOT NULL,
  `transaction_ref` varchar(200) DEFAULT NULL,
  `order_id` bigint NOT NULL,
  `gateway_order_id` varchar(100) DEFAULT NULL,
  `gateway_pay_url` varchar(2048) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_payments_order_id` (`order_id`),
  UNIQUE KEY `uk_payments_gateway_order_id` (`gateway_order_id`),
  CONSTRAINT `fk_payments_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4.2. Chèn 50 bản ghi giả lập, mỗi bảng 5 lệnh INSERT INTO.

-- users
INSERT INTO users (id, email, full_name, password, phone, is_active, created_at, updated_at) VALUES (1, 'u1@example.test', 'An', '$2a$10$WW4QkdsswSaO45VPsRrIju/miieHceyY/27ORqJovjzfK/PkwgBLa', '0900000001', 1, '2026-11-20', '2026-11-20');
INSERT INTO users (id, email, full_name, password, phone, is_active, created_at, updated_at) VALUES (2, 'u2@example.test', 'Bình', '$2a$10$WW4QkdsswSaO45VPsRrIju/miieHceyY/27ORqJovjzfK/PkwgBLa', '0900000002', 1, '2026-11-20', '2026-11-20');
INSERT INTO users (id, email, full_name, password, phone, is_active, created_at, updated_at) VALUES (3, 'u3@example.test', 'Chi', '$2a$10$WW4QkdsswSaO45VPsRrIju/miieHceyY/27ORqJovjzfK/PkwgBLa', '0900000003', 1, '2026-11-20', '2026-11-20');
INSERT INTO users (id, email, full_name, password, phone, is_active, created_at, updated_at) VALUES (4, 'u4@example.test', 'Dũng', '$2a$10$WW4QkdsswSaO45VPsRrIju/miieHceyY/27ORqJovjzfK/PkwgBLa', '0900000004', 1, '2026-11-20', '2026-11-20');
INSERT INTO users (id, email, full_name, password, phone, is_active, created_at, updated_at) VALUES (5, 'u5@example.test', 'Hà', '$2a$10$WW4QkdsswSaO45VPsRrIju/miieHceyY/27ORqJovjzfK/PkwgBLa', '0900000005', 1, '2026-11-20', '2026-11-20');

-- addresses
INSERT INTO addresses (id, user_id, full_name, phone, province, district, ward, detail, is_default) VALUES (1, 1, 'An', '0900000001', 'Hà Nội', 'Cầu Giấy', 'Dịch Vọng', '1 phố Mẫu', 1);
INSERT INTO addresses (id, user_id, full_name, phone, province, district, ward, detail, is_default) VALUES (2, 2, 'Bình', '0900000002', 'Hà Nội', 'Cầu Giấy', 'Dịch Vọng', '2 phố Mẫu', 1);
INSERT INTO addresses (id, user_id, full_name, phone, province, district, ward, detail, is_default) VALUES (3, 3, 'Chi', '0900000003', 'Hà Nội', 'Cầu Giấy', 'Dịch Vọng', '3 phố Mẫu', 1);
INSERT INTO addresses (id, user_id, full_name, phone, province, district, ward, detail, is_default) VALUES (4, 4, 'Dũng', '0900000004', 'Hà Nội', 'Cầu Giấy', 'Dịch Vọng', '4 phố Mẫu', 1);
INSERT INTO addresses (id, user_id, full_name, phone, province, district, ward, detail, is_default) VALUES (5, 5, 'Hà', '0900000005', 'Hà Nội', 'Cầu Giấy', 'Dịch Vọng', '5 phố Mẫu', 1);

-- shops
INSERT INTO shops (id, seller_id, name, rating, is_active, created_at) VALUES (1, 1, 'Góc Sách', 0, 1, '2026-11-20');
INSERT INTO shops (id, seller_id, name, rating, is_active, created_at) VALUES (2, 2, 'Mộc Trà', 0, 1, '2026-11-20');
INSERT INTO shops (id, seller_id, name, rating, is_active, created_at) VALUES (3, 3, 'Sắc Việt', 0, 1, '2026-11-20');
INSERT INTO shops (id, seller_id, name, rating, is_active, created_at) VALUES (4, 4, 'Gọn Nhà', 0, 1, '2026-11-20');
INSERT INTO shops (id, seller_id, name, rating, is_active, created_at) VALUES (5, 5, 'Bước Chạy', 0, 1, '2026-11-20');

-- categories
INSERT INTO categories (id, name, slug, parent_id, is_active, version) VALUES (1, 'Sách', 'sach', NULL, 1, 0);
INSERT INTO categories (id, name, slug, parent_id, is_active, version) VALUES (2, 'Văn phòng phẩm', 'van-phong-pham', 1, 1, 0);
INSERT INTO categories (id, name, slug, parent_id, is_active, version) VALUES (3, 'Trà', 'tra', NULL, 1, 0);
INSERT INTO categories (id, name, slug, parent_id, is_active, version) VALUES (4, 'Đồ gia dụng', 'do-gia-dung', NULL, 1, 0);
INSERT INTO categories (id, name, slug, parent_id, is_active, version) VALUES (5, 'Thể thao', 'the-thao', NULL, 1, 0);

-- products
INSERT INTO products (id, shop_id, category_id, name, price, stock_quantity, sold_count, average_rating, review_count, status, version, created_at, updated_at) VALUES (1, 1, 1, 'Sổ tay A5', 45000, 30, 0, 0, 0, 'ACTIVE', 0, '2026-11-20', '2026-11-20');
INSERT INTO products (id, shop_id, category_id, name, price, stock_quantity, sold_count, average_rating, review_count, status, version, created_at, updated_at) VALUES (2, 2, 2, 'Bút gel', 25000, 30, 0, 0, 0, 'ACTIVE', 0, '2026-11-20', '2026-11-20');
INSERT INTO products (id, shop_id, category_id, name, price, stock_quantity, sold_count, average_rating, review_count, status, version, created_at, updated_at) VALUES (3, 3, 3, 'Trà sen', 90000, 30, 0, 0, 0, 'ACTIVE', 0, '2026-11-20', '2026-11-20');
INSERT INTO products (id, shop_id, category_id, name, price, stock_quantity, sold_count, average_rating, review_count, status, version, created_at, updated_at) VALUES (4, 4, 4, 'Cốc sứ', 65000, 30, 1, 0, 0, 'ACTIVE', 0, '2026-11-20', '2026-11-20');
INSERT INTO products (id, shop_id, category_id, name, price, stock_quantity, sold_count, average_rating, review_count, status, version, created_at, updated_at) VALUES (5, 5, 5, 'Dây nhảy', 80000, 30, 0, 0, 0, 'ACTIVE', 0, '2026-11-20', '2026-11-20');

-- specific_products
INSERT INTO specific_products (id, product_id, name, sku, price, stock_quantity, is_active, created_at, updated_at) VALUES (1, 1, 'Kẻ ngang', 'SKU-001', 50000, 12, 1, '2026-11-20', '2026-11-20');
INSERT INTO specific_products (id, product_id, name, sku, price, stock_quantity, is_active, created_at, updated_at) VALUES (2, 2, 'Màu xanh', 'SKU-002', 30000, 12, 1, '2026-11-20', '2026-11-20');
INSERT INTO specific_products (id, product_id, name, sku, price, stock_quantity, is_active, created_at, updated_at) VALUES (3, 3, 'Hộp 100 g', 'SKU-003', 100000, 12, 1, '2026-11-20', '2026-11-20');
INSERT INTO specific_products (id, product_id, name, sku, price, stock_quantity, is_active, created_at, updated_at) VALUES (4, 4, 'Màu trắng', 'SKU-004', 70000, 12, 1, '2026-11-20', '2026-11-20');
INSERT INTO specific_products (id, product_id, name, sku, price, stock_quantity, is_active, created_at, updated_at) VALUES (5, 5, 'Dài 3 m', 'SKU-005', 85000, 12, 1, '2026-11-20', '2026-11-20');

-- cart_items
INSERT INTO cart_items (id, buyer_id, product_id, specific_product_id, quantity, added_at) VALUES (1, 2, 1, 1, 1, '2026-11-21');
INSERT INTO cart_items (id, buyer_id, product_id, specific_product_id, quantity, added_at) VALUES (2, 3, 2, 2, 1, '2026-11-21');
INSERT INTO cart_items (id, buyer_id, product_id, specific_product_id, quantity, added_at) VALUES (3, 4, 3, 3, 1, '2026-11-21');
INSERT INTO cart_items (id, buyer_id, product_id, specific_product_id, quantity, added_at) VALUES (4, 5, 4, 4, 1, '2026-11-21');
INSERT INTO cart_items (id, buyer_id, product_id, specific_product_id, quantity, added_at) VALUES (5, 1, 5, NULL, 1, '2026-11-21');

-- orders
INSERT INTO orders (id, buyer_id, shop_id, address_snapshot, status, total_amount, idempotency_key, created_at, updated_at) VALUES (1, 2, 1, JSON_OBJECT('id', 2, 'userId', 2, 'fullName', 'Bình', 'phone', '0900000002', 'province', 'Hà Nội', 'district', 'Cầu Giấy', 'ward', 'Dịch Vọng', 'detail', '2 phố Mẫu', 'isDefault', TRUE), 'PENDING', 100000, 'order-demo-1', '2026-11-20', '2026-11-21');
INSERT INTO orders (id, buyer_id, shop_id, address_snapshot, status, total_amount, idempotency_key, created_at, updated_at) VALUES (2, 3, 2, JSON_OBJECT('id', 3, 'userId', 3, 'fullName', 'Chi', 'phone', '0900000003', 'province', 'Hà Nội', 'district', 'Cầu Giấy', 'ward', 'Dịch Vọng', 'detail', '3 phố Mẫu', 'isDefault', TRUE), 'CONFIRMED', 30000, 'order-demo-2', '2026-11-20', '2026-11-21');
INSERT INTO orders (id, buyer_id, shop_id, address_snapshot, status, total_amount, idempotency_key, created_at, updated_at) VALUES (3, 4, 3, JSON_OBJECT('id', 4, 'userId', 4, 'fullName', 'Dũng', 'phone', '0900000004', 'province', 'Hà Nội', 'district', 'Cầu Giấy', 'ward', 'Dịch Vọng', 'detail', '4 phố Mẫu', 'isDefault', TRUE), 'SHIPPING', 200000, 'order-demo-3', '2026-11-20', '2026-11-21');
INSERT INTO orders (id, buyer_id, shop_id, address_snapshot, status, total_amount, idempotency_key, created_at, updated_at) VALUES (4, 5, 4, JSON_OBJECT('id', 5, 'userId', 5, 'fullName', 'Hà', 'phone', '0900000005', 'province', 'Hà Nội', 'district', 'Cầu Giấy', 'ward', 'Dịch Vọng', 'detail', '5 phố Mẫu', 'isDefault', TRUE), 'COMPLETED', 70000, 'order-demo-4', '2026-11-20', '2026-11-21');
INSERT INTO orders (id, buyer_id, shop_id, address_snapshot, status, total_amount, idempotency_key, created_at, updated_at) VALUES (5, 1, 5, JSON_OBJECT('id', 1, 'userId', 1, 'fullName', 'An', 'phone', '0900000001', 'province', 'Hà Nội', 'district', 'Cầu Giấy', 'ward', 'Dịch Vọng', 'detail', '1 phố Mẫu', 'isDefault', TRUE), 'CANCELLED', 80000, 'order-demo-5', '2026-11-20', '2026-11-21');

-- order_items
INSERT INTO order_items (id, order_id, shop_id, product_id, specific_product_id, product_name, product_price, quantity, total_price) VALUES (1, 1, 1, 1, 1, 'Sổ tay A5 - Kẻ ngang', 50000, 2, 100000);
INSERT INTO order_items (id, order_id, shop_id, product_id, specific_product_id, product_name, product_price, quantity, total_price) VALUES (2, 2, 2, 2, 2, 'Bút gel - Màu xanh', 30000, 1, 30000);
INSERT INTO order_items (id, order_id, shop_id, product_id, specific_product_id, product_name, product_price, quantity, total_price) VALUES (3, 3, 3, 3, 3, 'Trà sen - Hộp 100 g', 100000, 2, 200000);
INSERT INTO order_items (id, order_id, shop_id, product_id, specific_product_id, product_name, product_price, quantity, total_price) VALUES (4, 4, 4, 4, 4, 'Cốc sứ - Màu trắng', 70000, 1, 70000);
INSERT INTO order_items (id, order_id, shop_id, product_id, specific_product_id, product_name, product_price, quantity, total_price) VALUES (5, 5, 5, 5, NULL, 'Dây nhảy', 80000, 1, 80000);

-- payments
INSERT INTO payments (id, order_id, amount, method, status, paid_at, transaction_ref, gateway_order_id) VALUES (1, 1, 100000, 'COD', 'PENDING', NULL, NULL, NULL);
INSERT INTO payments (id, order_id, amount, method, status, paid_at, transaction_ref, gateway_order_id) VALUES (2, 2, 30000, 'ZALOPAY', 'PAID', '2026-11-21', 'txn-demo-2', 'zp-demo-2');
INSERT INTO payments (id, order_id, amount, method, status, paid_at, transaction_ref, gateway_order_id) VALUES (3, 3, 200000, 'ZALOPAY', 'PAID', '2026-11-21', 'txn-demo-3', 'zp-demo-3');
INSERT INTO payments (id, order_id, amount, method, status, paid_at, transaction_ref, gateway_order_id) VALUES (4, 4, 70000, 'ZALOPAY', 'PAID', '2026-11-21', 'txn-demo-4', 'zp-demo-4');
INSERT INTO payments (id, order_id, amount, method, status, paid_at, transaction_ref, gateway_order_id) VALUES (5, 5, 80000, 'ZALOPAY', 'FAILED', NULL, NULL, 'zp-demo-5');

-- 4.3. Truy vấn kiểm tra.

-- Tìm người dùng theo email duy nhất.
SELECT id, full_name, email FROM users WHERE email = 'u2@example.test';

-- Kiểm tra địa chỉ nhận hàng mặc định.
SELECT id, full_name, detail, province FROM addresses WHERE id = 2 AND is_default = 1;

-- Tìm gian hàng theo mã người bán duy nhất.
SELECT id, name, is_active FROM shops WHERE seller_id = 2;

-- Tìm danh mục theo slug duy nhất.
SELECT id, name, parent_id FROM categories WHERE slug = 'van-phong-pham';

-- Tra cứu giá và tồn kho theo mã sản phẩm.
SELECT id, name, price, stock_quantity FROM products WHERE id = 3;

-- Tra cứu biến thể theo SKU duy nhất.
SELECT id, product_id, name, price FROM specific_products WHERE sku = 'SKU-003';

-- Kiểm tra dòng giỏ hàng theo khóa chính.
SELECT buyer_id, product_id, specific_product_id, quantity FROM cart_items WHERE id = 3;

-- Tìm đơn theo mã chống lặp duy nhất.
SELECT id, buyer_id, shop_id, status, total_amount FROM orders WHERE idempotency_key = 'order-demo-3';

-- Đối chiếu thành tiền của dòng đơn hàng.
SELECT id, product_name, quantity, product_price, total_price, (total_price = quantity * product_price) AS amount_matches FROM order_items WHERE id = 3;

-- Đối chiếu giao dịch theo mã cổng thanh toán duy nhất.
SELECT order_id, amount, method, status FROM payments WHERE gateway_order_id = 'zp-demo-3';
