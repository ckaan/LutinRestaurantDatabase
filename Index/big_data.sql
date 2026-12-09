-- =====================================================================
-- CSC 370 Group 47 - Restaurant Management Database 
-- big_data.sql: a bigger copy of the data for the index tests 
-- =====================================================================

USE restaurant_ops;

-- a table of the numbers 1 to 20,000, made from the digits 0-9
DROP TABLE IF EXISTS Digit;
DROP TABLE IF EXISTS Numbers;
CREATE TABLE Digit (d INT);
INSERT INTO Digit VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9);

CREATE TABLE Numbers (n INT PRIMARY KEY);
INSERT INTO Numbers
SELECT a.d + 10 * b.d + 100 * c.d + 1000 * e.d + 10000 * f.d + 1
FROM Digit AS a, Digit AS b, Digit AS c, Digit AS e, Digit AS f
WHERE a.d + 10 * b.d + 100 * c.d + 1000 * e.d + 10000 * f.d < 20000;


INSERT INTO CustomerOrder (order_id, restaurant_id, customer_id, channel, status, payment_type, tip, created_at)
SELECT 10000 + n,
       2 - (n % 2),
       IF(n % 4 = 0, NULL, 1 + n % 7),
       ELT(1 + n % 3, 'IN_PERSON', 'PHONE', 'ONLINE'),
       'FULFILLED',
       ELT(1 + n % 4, 'CASH', 'CARD', 'ONLINE', 'THIRD_PARTY'),
       n % 5,
       TIMESTAMP('2025-01-01 11:00:00') + INTERVAL (n DIV 29) DAY + INTERVAL ((n % 29) * 22) MINUTE
FROM Numbers;

-- 2 items for each order, from the menu of the order's restaurant
INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price)
SELECT o.order_id, 1, m.menu_item_id, 1 + o.order_id % 3, m.price
FROM CustomerOrder AS o
JOIN MenuItem AS m ON (m.menu_item_id = IF(o.restaurant_id = 1,
                                           ELT(1 + o.order_id % 9, 1, 2, 3, 4, 5, 6, 7, 8, 12),
                                           ELT(1 + o.order_id % 3, 9, 10, 11)))
WHERE o.order_id > 10000;

INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price)
SELECT o.order_id, 2, m.menu_item_id, 1, m.price
FROM CustomerOrder AS o
JOIN MenuItem AS m ON (m.menu_item_id = IF(o.restaurant_id = 1,
                                           ELT(1 + (o.order_id + 4) % 9, 1, 2, 3, 4, 5, 6, 7, 8, 12),
                                           ELT(1 + (o.order_id + 1) % 3, 9, 10, 11)))
WHERE o.order_id > 10000;

-- 6,300 shifts: each of the 9 staff members works one 6-hour shift a day for 700 days
INSERT INTO Shift (shift_id, staff_id, start_at, end_at)
SELECT 10000 + n,
       1 + n % 9,
       TIMESTAMP('2025-01-01') + INTERVAL (n DIV 9) DAY + INTERVAL (9 + (n % 3) * 4) HOUR,
       TIMESTAMP('2025-01-01') + INTERVAL (n DIV 9) DAY + INTERVAL (15 + (n % 3) * 4) HOUR
FROM Numbers
WHERE n <= 6300;

DROP TABLE Numbers;
DROP TABLE Digit;

-- update the statistics MySQL uses to choose a plan
ANALYZE TABLE CustomerOrder, OrderItem, Shift;

-- Expected: 20027 orders, 40050 order items, 6310 shifts (sample data + new rows)
SELECT (SELECT COUNT(*) FROM CustomerOrder) AS orders,
       (SELECT COUNT(*) FROM OrderItem)     AS order_items,
       (SELECT COUNT(*) FROM Shift)         AS shifts;