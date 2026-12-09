-- =====================================================================
-- CSC 370 Group 47 - Restaurant Management Databas
-- index_test.sql: EXPLAIN before and after adding B+-tree indexes (F-G3)
-- =====================================================================

USE restaurant_ops;

-- Table sizes for the I/O estimates (one InnoDB page = 16 KB)
SELECT table_name, table_rows, data_length, ROUND(data_length / 16384) AS pages
FROM information_schema.TABLES
WHERE table_schema = 'restaurant_ops'
  AND table_name IN ('CustomerOrder', 'OrderItem', 'Shift');

-- ---------------------------------------------------------------------
-- BEFORE: only the indexes MySQL made for keys and foreign keys
-- ---------------------------------------------------------------------

-- I1 (Q51): last month's revenue of every restaurant
EXPLAIN SELECT o.restaurant_id, SUM(oi.quantity * oi.unit_price) AS revenue
FROM CustomerOrder AS o
JOIN OrderItem AS oi ON (o.order_id = oi.order_id)
WHERE o.created_at >= '2026-10-01' AND o.created_at < '2026-11-01'
GROUP BY o.restaurant_id;

-- I2 (Q32): orders and revenue of one restaurant, last week
EXPLAIN SELECT DATE(o.created_at) AS day, o.channel,
       COUNT(DISTINCT o.order_id) AS orders, SUM(oi.quantity * oi.unit_price) AS revenue
FROM CustomerOrder AS o
JOIN OrderItem AS oi ON (o.order_id = oi.order_id)
WHERE o.restaurant_id = 1
  AND o.created_at >= '2026-11-01' AND o.created_at < '2026-11-08'
GROUP BY DATE(o.created_at), o.channel;

-- I3 (Q48): busiest hours of one restaurant, last 30 days
EXPLAIN SELECT HOUR(created_at) AS hour, COUNT(order_id) AS orders
FROM CustomerOrder
WHERE restaurant_id = 1
  AND created_at >= '2026-10-09' AND created_at < '2026-11-08'
GROUP BY HOUR(created_at);

-- I4 (Q49): orders on one day, written with DATE() like in Q49
EXPLAIN SELECT HOUR(created_at) AS hour, COUNT(order_id) AS orders
FROM CustomerOrder
WHERE DATE(created_at) = '2026-11-02'
GROUP BY HOUR(created_at);

-- I5 (Q2/Q3): all shifts of next week
EXPLAIN SELECT shift_id, staff_id, start_at, end_at
FROM Shift
WHERE start_at >= '2026-11-09' AND start_at < '2026-11-16';

-- ---------------------------------------------------------------------
-- Add the indexes (B+-trees in InnoDB)
-- ---------------------------------------------------------------------

CREATE INDEX idx_order_created ON CustomerOrder (created_at);
CREATE INDEX idx_order_restaurant_created ON CustomerOrder (restaurant_id, created_at);
CREATE INDEX idx_shift_start ON Shift (start_at);
ANALYZE TABLE CustomerOrder, Shift;

-- ---------------------------------------------------------------------
-- AFTER: the same queries
-- ---------------------------------------------------------------------

-- I1 (Q51)
EXPLAIN SELECT o.restaurant_id, SUM(oi.quantity * oi.unit_price) AS revenue
FROM CustomerOrder AS o
JOIN OrderItem AS oi ON (o.order_id = oi.order_id)
WHERE o.created_at >= '2026-10-01' AND o.created_at < '2026-11-01'
GROUP BY o.restaurant_id;

-- I2 (Q32)
EXPLAIN SELECT DATE(o.created_at) AS day, o.channel,
       COUNT(DISTINCT o.order_id) AS orders, SUM(oi.quantity * oi.unit_price) AS revenue
FROM CustomerOrder AS o
JOIN OrderItem AS oi ON (o.order_id = oi.order_id)
WHERE o.restaurant_id = 1
  AND o.created_at >= '2026-11-01' AND o.created_at < '2026-11-08'
GROUP BY DATE(o.created_at), o.channel;

-- I3 (Q48)
EXPLAIN SELECT HOUR(created_at) AS hour, COUNT(order_id) AS orders
FROM CustomerOrder
WHERE restaurant_id = 1
  AND created_at >= '2026-10-09' AND created_at < '2026-11-08'
GROUP BY HOUR(created_at);

-- I4 (Q49) with DATE(): the index on created_at cannot be used,
-- because the index is sorted by created_at, not by DATE(created_at)
EXPLAIN SELECT HOUR(created_at) AS hour, COUNT(order_id) AS orders
FROM CustomerOrder
WHERE DATE(created_at) = '2026-11-02'
GROUP BY HOUR(created_at);

-- I4 rewritten as a range on created_at: now the index can be used
EXPLAIN SELECT HOUR(created_at) AS hour, COUNT(order_id) AS orders
FROM CustomerOrder
WHERE created_at >= '2026-11-02' AND created_at < '2026-11-03'
GROUP BY HOUR(created_at);

-- I5 (Q2/Q3)
EXPLAIN SELECT shift_id, staff_id, start_at, end_at
FROM Shift
WHERE start_at >= '2026-11-09' AND start_at < '2026-11-16';

-- ---------------------------------------------------------------------
-- Real number of rows each query needs (to compare with EXPLAIN's rows)
-- ---------------------------------------------------------------------
SELECT (SELECT COUNT(*) FROM CustomerOrder WHERE created_at >= '2026-10-01' AND created_at < '2026-11-01') AS i1_rows,
       (SELECT COUNT(*) FROM CustomerOrder WHERE restaurant_id = 1 AND created_at >= '2026-11-01' AND created_at < '2026-11-08') AS i2_rows,
       (SELECT COUNT(*) FROM CustomerOrder WHERE restaurant_id = 1 AND created_at >= '2026-10-09' AND created_at < '2026-11-08') AS i3_rows,
       (SELECT COUNT(*) FROM CustomerOrder WHERE created_at >= '2026-11-02' AND created_at < '2026-11-03') AS i4_rows,
       (SELECT COUNT(*) FROM Shift WHERE start_at >= '2026-11-09' AND start_at < '2026-11-16') AS i5_rows;

