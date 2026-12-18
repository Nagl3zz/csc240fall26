-- AOF Gear Order Management
-- Jonathan Nagle | CSC-240-200 - Database Programming
-- Running this script resets the aof_gear_demo database.

DROP DATABASE IF EXISTS aof_gear_demo;
CREATE DATABASE aof_gear_demo;
USE aof_gear_demo;

-- Tables

CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    organization VARCHAR(100),
    email VARCHAR(150) UNIQUE
);

CREATE TABLE products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL
);

CREATE TABLE product_variants (
    variant_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    size VARCHAR(20) NOT NULL,
    color VARCHAR(30) NOT NULL,
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    stock INT NOT NULL CHECK (stock >= 0),
    UNIQUE (product_id, size, color),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,
    status ENUM('Pending', 'In Production', 'Ready', 'Completed')
        NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    variant_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    customization VARCHAR(255),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (variant_id) REFERENCES product_variants(variant_id)
);

CREATE TABLE payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    payment_date DATE NOT NULL,
    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    method ENUM('Cash', 'Card', 'Check', 'Online') NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE TABLE status_history (
    history_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    old_status VARCHAR(20) NOT NULL,
    new_status VARCHAR(20) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- Change the delimiter for triggers, functions and stored procedures.

DELIMITER $$

-- Triggers

-- Deduct inventory when an order item is added.
CREATE TRIGGER reserve_stock
BEFORE INSERT ON order_items
FOR EACH ROW
BEGIN
    IF NEW.quantity IS NULL OR NEW.quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantity must be positive';
    END IF;

    UPDATE product_variants
    SET stock = stock - NEW.quantity
    WHERE variant_id = NEW.variant_id
      AND stock >= NEW.quantity;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient stock or invalid product variant';
    END IF;
END$$

-- Prevent changes to existing order items to keep inventory accurate.
CREATE TRIGGER prevent_line_update
BEFORE UPDATE ON order_items
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Cannot update an existing order item';
END$$

CREATE TRIGGER prevent_line_delete
BEFORE DELETE ON order_items
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Cannot delete an existing order item';
END$$

-- Record changes to an order's status.
CREATE TRIGGER log_status
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO status_history (order_id, old_status, new_status)
        VALUES (NEW.order_id, OLD.status, NEW.status);
    END IF;
END$$

-- Functions

-- Calculate the total price of an order.
CREATE FUNCTION order_total(p_order_id INT)
RETURNS DECIMAL(14,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE total DECIMAL(14,2);

    SELECT COALESCE(SUM(quantity * unit_price), 0)
    INTO total
    FROM order_items
    WHERE order_id = p_order_id;

    RETURN total;
END$$

-- Calculate the remaining balance after payments.
CREATE FUNCTION order_balance(p_order_id INT)
RETURNS DECIMAL(14,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE paid DECIMAL(14,2);

    SELECT COALESCE(SUM(amount), 0)
    INTO paid
    FROM payments
    WHERE order_id = p_order_id;

    RETURN order_total(p_order_id) - paid;
END$$

-- Stored Procedures

-- Create an order and return the new order ID.
CREATE PROCEDURE create_order(
    IN p_customer INT,
    OUT p_order INT
)
BEGIN
    INSERT INTO orders (customer_id, order_date)
    VALUES (p_customer, CURRENT_DATE());

    SET p_order = LAST_INSERT_ID();
END$$

-- Add a product to an order using its current price.
CREATE PROCEDURE add_order_item(
    IN p_order INT,
    IN p_variant INT,
    IN p_qty INT,
    IN p_custom VARCHAR(255)
)
BEGIN
    DECLARE v_price DECIMAL(10,2) DEFAULT NULL;

    SELECT price INTO v_price
    FROM product_variants
    WHERE variant_id = p_variant;

    IF v_price IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid product variant';
    END IF;

    INSERT INTO order_items
        (order_id, variant_id, quantity, unit_price, customization)
    VALUES
        (p_order, p_variant, p_qty, v_price, p_custom);
END$$

-- Update the production status of an order.
CREATE PROCEDURE update_order_status(
    IN p_order INT,
    IN p_status VARCHAR(20)
)
BEGIN
    IF p_status IS NULL OR
       p_status NOT IN ('Pending', 'In Production', 'Ready', 'Completed') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid order status';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM orders
        WHERE order_id = p_order
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order not found';
    END IF;

    UPDATE orders
    SET status = p_status
    WHERE order_id = p_order;
END$$

-- Change the delimiter back.

DELIMITER ;

-- Views

-- Show order totals, payments and remaining balances.
-- Items and payments are totaled separately to avoid counting them twice.
CREATE VIEW order_summary AS
SELECT
    o.order_id,
    c.customer_id,
    c.customer_name,
    c.organization,
    o.order_date,
    o.status,
    COALESCE(i.total, 0) AS order_total,
    COALESCE(p.paid, 0) AS paid,
    COALESCE(i.total, 0) - COALESCE(p.paid, 0) AS balance
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS total
    FROM order_items
    GROUP BY order_id
) i ON i.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, SUM(amount) AS paid
    FROM payments
    GROUP BY order_id
) p ON p.order_id = o.order_id;

-- Show the items that still need to be made.
CREATE VIEW production_queue AS
SELECT
    o.order_id,
    c.customer_name,
    p.product_name,
    v.size,
    v.color,
    i.quantity,
    i.customization,
    o.status
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items i ON i.order_id = o.order_id
JOIN product_variants v ON v.variant_id = i.variant_id
JOIN products p ON p.product_id = v.product_id
WHERE o.status IN ('Pending', 'In Production');

-- Show products with ten or fewer units in stock.
CREATE VIEW low_stock AS
SELECT
    v.variant_id,
    p.product_name,
    v.size,
    v.color,
    v.stock
FROM product_variants v
JOIN products p ON p.product_id = v.product_id
WHERE v.stock <= 10;

-- Sample Data

-- Continuing my theme throughout the semester of using Boston athletes.
-- The email addresses and transactions are fictional, not actual customer data.
INSERT INTO customers (customer_name, organization, email)
VALUES
    ('Jayson Tatum', 'Boston Celtics', 'jtatum0@example.com'),
    ('David Pastrnak', 'Boston Bruins', 'pastabruins@example.com'),
    ('David Ortiz', 'Boston Red Sox', 'bigpapi34@example.com'),
    ('Tom Brady', 'New England Patriots', 'goat12@example.com');

INSERT INTO products (product_name, category)
VALUES
    ('Custom T-Shirt', 'Apparel'),
    ('Custom Hoodie', 'Apparel'),
    ('Rhinestone Tank', 'Apparel'),
    ('DTF Transfer', 'Transfer');

INSERT INTO product_variants (product_id, size, color, price, stock)
VALUES
    (1, 'Youth L', 'Black', 15, 30),
    (1, 'Adult M', 'Black', 15, 25),
    (2, 'Adult L', 'Black', 30, 20),
    (3, 'Adult S', 'Black', 20, 15),
    (4, '10 inch', 'Full Color', 5, 50),
    (2, 'Youth L', 'Gray', 30, 8);

INSERT INTO orders (customer_id, order_date)
VALUES
    (1, '2026-11-20'),
    (2, '2026-11-22'),
    (3, '2026-11-25');

-- Add items to the sample orders using the stored procedure.
CALL add_order_item(1, 1, 12, 'Basketball design - Tatum 0');
CALL add_order_item(1, 4, 8, 'Silver rhinestone basketball design');
CALL add_order_item(2, 3, 10, 'Hockey design - Pastrnak 88');
CALL add_order_item(3, 5, 2, 'Baseball design - Ortiz 34');

INSERT INTO payments (order_id, payment_date, amount, method)
VALUES
    (1, '2026-11-20', 100, 'Check'),
    (1, '2026-11-21', 50, 'Check'),
    (2, '2026-11-22', 300, 'Card');

CALL update_order_status(1, 'In Production');
CALL update_order_status(2, 'Completed');

-- Execution Examples and Reports

-- Demonstrate the stored procedures by creating an additional order.
CALL create_order(4, @new_order);

-- Report 01 - New Order Created
SELECT @new_order AS new_order_id;

CALL add_order_item(@new_order, 2, 2, 'Football design - Brady 12');
CALL update_order_status(@new_order, 'In Production');

-- Report 02 - Order Total and Balance
-- Demonstrate both functions.
SELECT order_total(1) AS total, order_balance(1) AS balance;

-- Reports 03-05 demonstrate the views.

-- Report 03 - Customer Order Summary
SELECT *
FROM order_summary
ORDER BY order_id;

-- Report 04 - Production Queue
SELECT *
FROM production_queue
ORDER BY order_id;

-- Report 05 - Low Stock Inventory
SELECT *
FROM low_stock
ORDER BY stock;

-- Report 06 - Order Status History
-- Check that the status trigger recorded changes.
SELECT *
FROM status_history
ORDER BY history_id;

-- Report 07 - Inventory Reservation Check
-- Expected stock: 23 units.
SELECT variant_id, stock
FROM product_variants
WHERE variant_id = 2;

-- Report 08 - Sales by Product
-- Show the number of units ordered and total value for each product.
SELECT
    p.product_name,
    SUM(i.quantity) AS units,
    SUM(i.quantity * i.unit_price) AS ordered_sales
FROM products p
JOIN product_variants v ON v.product_id = p.product_id
JOIN order_items i ON i.variant_id = v.variant_id
GROUP BY p.product_id, p.product_name;

-- Report 09 - Outstanding Customer Balances
SELECT customer_name, SUM(balance) AS outstanding
FROM order_summary
GROUP BY customer_id, customer_name
HAVING SUM(balance) > 0;

-- Report 10 - Customers with Orders
SELECT c.customer_id, c.customer_name
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM orders o
    WHERE o.customer_id = c.customer_id
);

