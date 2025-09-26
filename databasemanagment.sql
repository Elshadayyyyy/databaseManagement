-- 1) Create database
CREATE DATABASE IF NOT EXISTS ecommerce_db
CHARACTER SET = 'utf8mb4'
COLLATE = 'utf8mb4_unicode_ci';
USE ecommerce_db;

-- Safety mode tho its optional 
SET sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- 2) Core reference tables
CREATE TABLE IF NOT EXISTS roles (
    role_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    PRIMARY KEY (role_id)
) ENGINE=InnoDB;

-- Countries (for shipping)
CREATE TABLE IF NOT EXISTS countries (
    country_id SMALLINT UNSIGNED AUTO_INCREMENT,
    iso2 CHAR(2) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    PRIMARY KEY (country_id)
) ENGINE=InnoDB;

-- 3) Users & authentication-related

CREATE TABLE IF NOT EXISTS users (
    user_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL, 
    full_name VARCHAR(200) NOT NULL,
    phone VARCHAR(30),
    role_id TINYINT UNSIGNED NOT NULL DEFAULT 1,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id),
    FOREIGN KEY (role_id) REFERENCES roles(role_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Addresses (one user can have many addresses)
CREATE TABLE IF NOT EXISTS addresses (
    address_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id BIGINT UNSIGNED NOT NULL,
    label VARCHAR(60) DEFAULT 'Home', 
    street VARCHAR(255) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100),
    postal_code VARCHAR(30),
    country_id SMALLINT UNSIGNED NOT NULL,
    is_default TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (address_id),
    INDEX idx_addresses_user (user_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (country_id) REFERENCES countries(country_id) ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 4) Categories & tags

CREATE TABLE IF NOT EXISTS categories (
    category_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    parent_id INT UNSIGNED DEFAULT NULL,
    name VARCHAR(120) NOT NULL,
    slug VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (category_id),
    FOREIGN KEY (parent_id) REFERENCES categories(category_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS tags (
    tag_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(50) NOT NULL UNIQUE,
    PRIMARY KEY (tag_id)
) ENGINE=InnoDB;

-- 5) Products and related tables

CREATE TABLE IF NOT EXISTS products (
    product_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    sku VARCHAR(100) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    short_description VARCHAR(512),
    long_description TEXT,
    price DECIMAL(12,2) NOT NULL CHECK (price >= 0),
    msrp DECIMAL(12,2) DEFAULT NULL CHECK (msrp >= 0),
    weight_kg DECIMAL(8,3) DEFAULT NULL CHECK (weight_kg >= 0),
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (product_id),
    FULLTEXT KEY ft_products_name_desc (name, short_description, long_description)
) ENGINE=InnoDB;

-- Product <-> Category (many-to-many, product can belong to multiple categories and catagory may have multiple product)
CREATE TABLE IF NOT EXISTS product_categories (
    product_id BIGINT UNSIGNED NOT NULL,
    category_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (product_id, category_id),
    INDEX (category_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS product_images (
    image_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    product_id BIGINT UNSIGNED NOT NULL,
    url VARCHAR(1024) NOT NULL,
    alt_text VARCHAR(255),
    order_index SMALLINT UNSIGNED DEFAULT 0,
    is_primary TINYINT(1) DEFAULT 0,
    PRIMARY KEY (image_id),
    INDEX idx_prod_images_product (product_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Product <-> Tag (M:N)
CREATE TABLE IF NOT EXISTS product_tags (
    product_id BIGINT UNSIGNED NOT NULL,
    tag_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (product_id, tag_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tags(tag_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 6) Inventory & Suppliers

CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    contact_email VARCHAR(255),
    phone VARCHAR(50),
    address VARCHAR(512),
    PRIMARY KEY (supplier_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS product_inventory (
    inventory_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    product_id BIGINT UNSIGNED NOT NULL,
    supplier_id INT UNSIGNED DEFAULT NULL,
    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    reorder_level INT NOT NULL DEFAULT 5 CHECK (reorder_level >= 0),
    last_restock_at TIMESTAMP NULL DEFAULT NULL,
    PRIMARY KEY (inventory_id),
    UNIQUE KEY uq_inventory_product (product_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 7) Orders, order items, payments, shipping

CREATE TABLE IF NOT EXISTS orders (
    order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id BIGINT UNSIGNED NOT NULL,
    order_number VARCHAR(50) NOT NULL UNIQUE, 
    status ENUM('pending','paid','processing','shipped','delivered','cancelled','refunded') NOT NULL DEFAULT 'pending',
    subtotal DECIMAL(12,2) NOT NULL CHECK (subtotal >= 0),
    shipping DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (shipping >= 0),
    tax DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (tax >= 0),
    discount DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
    total DECIMAL(12,2) NOT NULL CHECK (total >= 0),
    shipping_address_id BIGINT UNSIGNED DEFAULT NULL,
    billing_address_id BIGINT UNSIGNED DEFAULT NULL,
    placed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (order_id),
    INDEX idx_orders_user (user_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id) ON DELETE SET NULL,
    FOREIGN KEY (billing_address_id) REFERENCES addresses(address_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    product_id BIGINT UNSIGNED NOT NULL,
    product_name_snapshot VARCHAR(255) NOT NULL,
    sku_snapshot VARCHAR(100) NOT NULL,
    unit_price DECIMAL(12,2) NOT NULL CHECK (unit_price >= 0),
    quantity INT NOT NULL CHECK (quantity > 0),
    line_total DECIMAL(12,2) NOT NULL CHECK (line_total >= 0),
    PRIMARY KEY (order_item_id),
    INDEX idx_order_items_order (order_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payments (
    payment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    payment_provider VARCHAR(50) NOT NULL, 
    provider_transaction_id VARCHAR(255),
    amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
    currency CHAR(3) NOT NULL DEFAULT 'USD',
    status ENUM('initiated','succeeded','failed','refunded') NOT NULL DEFAULT 'initiated',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (payment_id),
    INDEX idx_payments_order (order_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Shipping table to track shippings per order
CREATE TABLE IF NOT EXISTS shipments (
    shipment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    carrier VARCHAR(100) DEFAULT NULL,
    tracking_number VARCHAR(255),
    shipped_at TIMESTAMP NULL DEFAULT NULL,
    delivered_at TIMESTAMP NULL DEFAULT NULL,
    status ENUM('label_created','in_transit','out_for_delivery','delivered','exception') DEFAULT 'label_created',
    PRIMARY KEY (shipment_id),
    INDEX idx_shipments_order (order_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 8) Promotions

CREATE TABLE IF NOT EXISTS coupons (
    coupon_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    code VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    type ENUM('percent','fixed') NOT NULL DEFAULT 'fixed',
    amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
    min_order_amount DECIMAL(12,2) DEFAULT 0 CHECK (min_order_amount >= 0),
    usage_limit INT UNSIGNED DEFAULT NULL, 
    used_count INT UNSIGNED NOT NULL DEFAULT 0,
    valid_from DATE DEFAULT NULL,
    valid_to DATE DEFAULT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (coupon_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_coupons (
    order_coupon_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    coupon_id INT UNSIGNED NOT NULL,
    discount_amount DECIMAL(12,2) NOT NULL CHECK (discount_amount >= 0),
    PRIMARY KEY (order_coupon_id),
    INDEX (order_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (coupon_id) REFERENCES coupons(coupon_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 9) Reviews & Ratings

CREATE TABLE IF NOT EXISTS reviews (
    review_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    product_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    rating TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
    title VARCHAR(255),
    body TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_approved TINYINT(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (review_id),
    UNIQUE KEY uq_review_user_product (product_id, user_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 10) Audit & soft-delete helpers

CREATE TABLE IF NOT EXISTS order_history (
    history_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    changed_by BIGINT UNSIGNED DEFAULT NULL,
    old_status VARCHAR(50) NOT NULL,
    new_status VARCHAR(50) NOT NULL,
    note VARCHAR(255),
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (history_id),
    INDEX (order_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (changed_by) REFERENCES users(user_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 11) Useful indexes for performance
CREATE INDEX IF NOT EXISTS idx_products_sku_name ON products (sku(100), name(100));
CREATE INDEX IF NOT EXISTS idx_orders_placed_at ON orders (placed_at);
CREATE INDEX IF NOT EXISTS idx_inventory_quantity ON product_inventory (quantity);

-- 12) Views for common queries
CREATE OR REPLACE VIEW vw_daily_sales AS
SELECT
    DATE(o.placed_at) AS sales_date,
    COUNT(o.order_id) AS orders_count,
    SUM(o.total) AS gross_sales
FROM orders o
WHERE o.status IN ('paid','processing','shipped','delivered')
GROUP BY DATE(o.placed_at)
ORDER BY sales_date DESC;

-- Product stock view
CREATE OR REPLACE VIEW vw_product_stock AS
SELECT p.product_id, p.sku, p.name, COALESCE(pi.quantity,0) AS quantity, pi.reorder_level
FROM products p
LEFT JOIN product_inventory pi ON p.product_id = pi.product_id;

-- 13) Triggers 
DELIMITER $$
CREATE TRIGGER trg_after_order_item_insert
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    IF NEW.product_id IS NOT NULL THEN
        UPDATE product_inventory
        SET quantity = GREATEST(quantity - NEW.quantity, 0),
            last_restock_at = last_restock_at
        WHERE product_id = NEW.product_id;
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER trg_orders_update_history
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF NOT (OLD.status <=> NEW.status) THEN
        INSERT INTO order_history (order_id, changed_by, old_status, new_status, note)
        VALUES (OLD.order_id, NULL, OLD.status, NEW.status, CONCAT('Auto-logged at ', NOW()));
    END IF;
END$$
DELIMITER ;

-- 14) Stored procedure 
DELIMITER $$
CREATE PROCEDURE sp_create_order(
    IN p_user_id BIGINT,
    IN p_order_number VARCHAR(50),
    IN p_subtotal DECIMAL(12,2),
    IN p_shipping DECIMAL(10,2),
    IN p_tax DECIMAL(10,2),
    IN p_discount DECIMAL(10,2),
    OUT p_order_id BIGINT
)
BEGIN
    DECLARE v_total DECIMAL(12,2);
    SET v_total = p_subtotal + p_shipping + p_tax - p_discount;
    START TRANSACTION;
    INSERT INTO orders (user_id, order_number, subtotal, shipping, tax, discount, total)
    VALUES (p_user_id, p_order_number, p_subtotal, p_shipping, p_tax, p_discount, v_total);
    SET p_order_id = LAST_INSERT_ID();
    COMMIT;
END$$
DELIMITER ;

-- 15) Helpful constraints 

-- 16) Sample seed data

INSERT IGNORE INTO roles (role_id, role_name, description) VALUES
(1, 'customer', 'End customer'),
(2, 'admin', 'Administrator'),
(3, 'seller', 'Third-party seller');

INSERT IGNORE INTO countries (iso2, name) VALUES
('US','United States'), ('ET','Ethiopia'), ('GB','United Kingdom');

INSERT IGNORE INTO users (user_id, email, password_hash, full_name, phone, role_id)
VALUES
(1, 'alice@example.com', '$2y$...placeholderhash', 'Alice Demo', '+12025550123', 1),
(2, 'bob@example.com', '$2y$...placeholderhash', 'Bob Admin', '+12025550124', 2);

INSERT IGNORE INTO categories (category_id, name, slug, parent_id) VALUES
(1, 'Electronics', 'electronics', NULL),
(2, 'Phones', 'phones', 1),
(3, 'Accessories', 'accessories', 1);

INSERT IGNORE INTO tags (tag_id, name) VALUES
(1, 'new'), (2, 'popular'), (3, 'discount');

INSERT IGNORE INTO suppliers (supplier_id, name, contact_email) VALUES
(1, 'Global Supplies Ltd', 'supply@example.com');

INSERT IGNORE INTO products (product_id, sku, name, slug, short_description, price)
VALUES
(1, 'SKU-1001', 'SuperPhone X1', 'superphone-x1', 'Flagship phone with great camera', 699.00),
(2, 'SKU-1002', 'ChargePad Wireless', 'chargepad-wireless', 'Qi wireless charger', 29.99);

INSERT IGNORE INTO product_categories (product_id, category_id) VALUES
(1, 2), (2, 3);

INSERT IGNORE INTO product_tags (product_id, tag_id) VALUES
(1,1),(1,2),(2,3);

INSERT IGNORE INTO product_inventory (product_id, supplier_id, quantity, reorder_level)
VALUES (1,1,50,5),(2,1,200,10);

CALL sp_create_order(1, 'EC-20250926-0001', 728.99, 10.00, 0.00, 0.00, @new_oid);
SET @oid = @new_oid;

INSERT INTO order_items (order_id, product_id, product_name_snapshot, sku_snapshot, unit_price, quantity, line_total)
VALUES
(@oid, 1, 'SuperPhone X1', 'SKU-1001', 699.00, 1, 699.00),
(@oid, 2, 'ChargePad Wireless', 'SKU-1002', 29.99, 1, 29.99);

INSERT INTO payments (order_id, payment_provider, provider_transaction_id, amount, currency, status)
VALUES (@oid, 'stripe', 'ch_1Example', 728.99, 'USD', 'succeeded');

UPDATE orders SET status = 'paid' WHERE order_id = @oid;

