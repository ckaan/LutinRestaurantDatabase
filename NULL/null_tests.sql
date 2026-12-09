-- =====================================================================
-- CSC 370 Group 47 - Restaurant Management Database 
-- null_tests.sql: what NULLs do to the query results 
-- =====================================================================

USE restaurant_ops;

START TRANSACTION;

-- ---------------------------------------------------------------------
-- Part 1: NOT IN
-- ---------------------------------------------------------------------

-- Q12: StaffCredential.staff_id
INSERT INTO StaffCredential (staff_id, username, password_hash) VALUES (NULL, 'nobody', 'x');
-- Q14: Staff.role_name
INSERT INTO Staff (restaurant_id, role_name, name, hire_date) VALUES (1, NULL, 'No Role', '2026-11-01');
-- Q21: RecipeLine.menu_item_id
INSERT INTO RecipeLine (menu_item_id, inventory_item_id, qty_per_serving) VALUES (NULL, 1, 1.00);
-- Q28: MenuItem.price
INSERT INTO MenuItem (category_id, name, price) VALUES (1, 'No Price', NULL);
-- Q30: Reservation.table_id
INSERT INTO Reservation (table_id, customer_id, reserved_for, party_size) VALUES (NULL, 1, '2026-11-20 19:00:00', 2);
-- Q44: CampaignItem.menu_item_id
INSERT INTO CampaignItem (campaign_id, menu_item_id) VALUES (1, NULL);

-- What would happen with a column that CAN be NULL:
INSERT INTO KitchenTicket (ticket_id, order_id, batch_no, created_at) VALUES (901, 1, 9, '2026-11-08 13:00:00');

--NOT IN finds 0 tickets, even though ticket 901 has no items
SELECT COUNT(*) AS n1_not_in
FROM KitchenTicket
WHERE ticket_id NOT IN (SELECT ticket_id FROM OrderItem);

-- NOT EXISTS finds 1 ticket (901)
SELECT COUNT(*) AS n1_not_exists
FROM KitchenTicket AS t
WHERE NOT EXISTS (SELECT * FROM OrderItem AS oi WHERE oi.ticket_id = t.ticket_id);

-- ---------------------------------------------------------------------
-- Part 2: GROUP BY on a column that can be NULL
-- ---------------------------------------------------------------------


-- Before
SELECT section, COUNT(table_id) AS tables, SUM(seats) AS seats
FROM DiningTable WHERE restaurant_id = 1 GROUP BY section ORDER BY section;

INSERT INTO DiningTable (table_id, restaurant_id, label, seats, section) VALUES (901, 1, 'P1', 4, NULL);

-- After
SELECT section, COUNT(table_id) AS tables, SUM(seats) AS seats
FROM DiningTable WHERE restaurant_id = 1 GROUP BY section ORDER BY section;

-- Fixed
SELECT COALESCE(section, 'No section') AS section, COUNT(table_id) AS tables, SUM(seats) AS seats
FROM DiningTable WHERE restaurant_id = 1 GROUP BY COALESCE(section, 'No section') ORDER BY section;


-- Before
SELECT payment_type, COUNT(order_id) AS orders, ROUND(AVG(tip), 2) AS avg_tip
FROM CustomerOrder WHERE restaurant_id = 1 AND status = 'FULFILLED'
GROUP BY payment_type ORDER BY avg_tip DESC;

INSERT INTO CustomerOrder (order_id, restaurant_id, channel, status, payment_type, tip, created_at)
VALUES (901, 1, 'IN_PERSON', 'FULFILLED', NULL, 3.00, '2026-11-08 12:00:00');

-- After
SELECT payment_type, COUNT(order_id) AS orders, ROUND(AVG(tip), 2) AS avg_tip
FROM CustomerOrder WHERE restaurant_id = 1 AND status = 'FULFILLED'
GROUP BY payment_type ORDER BY avg_tip DESC;

-- Fixed
SELECT COALESCE(payment_type, 'NOT RECORDED') AS payment_type, COUNT(order_id) AS orders, ROUND(AVG(tip), 2) AS avg_tip
FROM CustomerOrder WHERE restaurant_id = 1 AND status = 'FULFILLED'
GROUP BY COALESCE(payment_type, 'NOT RECORDED') ORDER BY avg_tip DESC;

-- ---------------------------------------------------------------------
-- Part 3: COUNT, AVG, and SUM skip NULLs
-- ---------------------------------------------------------------------

-- Before
SELECT channel, COUNT(order_id) AS orders,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, started_at, finished_at)), 1) AS avg_prep_minutes
FROM CustomerOrder WHERE restaurant_id = 1 AND finished_at IS NOT NULL
GROUP BY channel ORDER BY channel;

INSERT INTO CustomerOrder (order_id, restaurant_id, channel, status, created_at, started_at, finished_at)
VALUES (902, 1, 'PHONE', 'FULFILLED', '2026-11-08 12:00:00', NULL, '2026-11-08 12:30:00');

-- After
SELECT channel, COUNT(order_id) AS orders,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, started_at, finished_at)), 1) AS avg_prep_minutes
FROM CustomerOrder WHERE restaurant_id = 1 AND finished_at IS NOT NULL
GROUP BY channel ORDER BY channel;

-- Fixed
SELECT channel, COUNT(order_id) AS orders,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, started_at, finished_at)), 1) AS avg_prep_minutes
FROM CustomerOrder WHERE restaurant_id = 1 AND finished_at IS NOT NULL AND started_at IS NOT NULL
GROUP BY channel ORDER BY channel;


-- Before
SELECT i.name, ROUND(SUM(-s.quantity_delta * s.unit_cost), 2) AS waste_cost
FROM StockMovement AS s JOIN InventoryItem AS i ON (s.inventory_item_id = i.inventory_item_id)
WHERE i.restaurant_id = 1 AND s.movement_type = 'WASTE'
  AND s.occurred_at >= '2026-10-01' AND s.occurred_at < '2026-11-01'
GROUP BY i.name ORDER BY waste_cost DESC;

INSERT INTO StockMovement (inventory_item_id, movement_type, quantity_delta, unit_cost, reason, occurred_at)
VALUES (1, 'WASTE', -5.00, NULL, 'Dropped on the floor', '2026-10-20 15:00:00');

-- After
SELECT i.name, ROUND(SUM(-s.quantity_delta * s.unit_cost), 2) AS waste_cost
FROM StockMovement AS s JOIN InventoryItem AS i ON (s.inventory_item_id = i.inventory_item_id)
WHERE i.restaurant_id = 1 AND s.movement_type = 'WASTE'
  AND s.occurred_at >= '2026-10-01' AND s.occurred_at < '2026-11-01'
GROUP BY i.name ORDER BY waste_cost DESC;

-- Fixed
SELECT i.name, ROUND(SUM(-s.quantity_delta * s.unit_cost), 2) AS waste_cost,
       COUNT(*) - COUNT(s.unit_cost) AS rows_without_cost
FROM StockMovement AS s JOIN InventoryItem AS i ON (s.inventory_item_id = i.inventory_item_id)
WHERE i.restaurant_id = 1 AND s.movement_type = 'WASTE'
  AND s.occurred_at >= '2026-10-01' AND s.occurred_at < '2026-11-01'
GROUP BY i.name ORDER BY waste_cost DESC;

-- Before
SELECT m.name, m.price, ROUND(cost.ingredient_cost, 2) AS ingredient_cost,
       ROUND(m.price - cost.ingredient_cost, 2) AS margin
FROM MenuItem AS m
JOIN MenuCategory AS c ON (m.category_id = c.category_id)
JOIN (SELECT r.menu_item_id, SUM(r.qty_per_serving * a.avg_cost) AS ingredient_cost
      FROM RecipeLine AS r
      JOIN (SELECT inventory_item_id, AVG(unit_cost) AS avg_cost
            FROM StockMovement WHERE movement_type = 'RECEIVE'
            GROUP BY inventory_item_id) AS a ON (r.inventory_item_id = a.inventory_item_id)
      GROUP BY r.menu_item_id) AS cost ON (m.menu_item_id = cost.menu_item_id)
WHERE c.restaurant_id = 1 AND m.name = 'Burger';

INSERT INTO InventoryItem (inventory_item_id, restaurant_id, name, unit) VALUES (901, 1, 'Truffle Oil', 'ml');
INSERT INTO RecipeLine (menu_item_id, inventory_item_id, qty_per_serving) VALUES (3, 901, 5.00);
INSERT INTO StockMovement (inventory_item_id, movement_type, quantity_delta, unit_cost, occurred_at)
VALUES (901, 'RECEIVE', 250.00, NULL, '2026-11-05 10:00:00');

-- After
SELECT m.name, m.price, ROUND(cost.ingredient_cost, 2) AS ingredient_cost,
       ROUND(m.price - cost.ingredient_cost, 2) AS margin
FROM MenuItem AS m
JOIN MenuCategory AS c ON (m.category_id = c.category_id)
JOIN (SELECT r.menu_item_id, SUM(r.qty_per_serving * a.avg_cost) AS ingredient_cost
      FROM RecipeLine AS r
      JOIN (SELECT inventory_item_id, AVG(unit_cost) AS avg_cost
            FROM StockMovement WHERE movement_type = 'RECEIVE'
            GROUP BY inventory_item_id) AS a ON (r.inventory_item_id = a.inventory_item_id)
      GROUP BY r.menu_item_id) AS cost ON (m.menu_item_id = cost.menu_item_id)
WHERE c.restaurant_id = 1 AND m.name = 'Burger';

-- Fixed
SELECT m.name, m.price, ROUND(cost.ingredient_cost, 2) AS ingredient_cost,
       ROUND(m.price - cost.ingredient_cost, 2) AS margin
FROM MenuItem AS m
JOIN MenuCategory AS c ON (m.category_id = c.category_id)
JOIN (SELECT r.menu_item_id,
             IF(COUNT(a.avg_cost) < COUNT(*), NULL, SUM(r.qty_per_serving * a.avg_cost)) AS ingredient_cost
      FROM RecipeLine AS r
      JOIN (SELECT inventory_item_id, AVG(unit_cost) AS avg_cost
            FROM StockMovement WHERE movement_type = 'RECEIVE'
            GROUP BY inventory_item_id) AS a ON (r.inventory_item_id = a.inventory_item_id)
      GROUP BY r.menu_item_id) AS cost ON (m.menu_item_id = cost.menu_item_id)
WHERE c.restaurant_id = 1 AND m.name = 'Burger';

-- ---------------------------------------------------------------------
-- Part 4: joins on a column that can be NULL
-- ---------------------------------------------------------------------

--  Before
SELECT s.staff_id, s.name,
       ROUND(SUM(TIMESTAMPDIFF(MINUTE, cin.occurred_at, cout.occurred_at)) / 60, 2) AS hours_worked
FROM TimeClockEvent AS cin
JOIN TimeClockEvent AS cout ON (cin.shift_id = cout.shift_id)
JOIN Staff AS s ON (cin.staff_id = s.staff_id)
WHERE cin.event_type = 'CLOCK_IN' AND cout.event_type = 'CLOCK_OUT'
  AND cin.occurred_at >= '2026-11-02' AND cin.occurred_at < '2026-11-09'
GROUP BY s.staff_id, s.name ORDER BY s.name;

INSERT INTO TimeClockEvent (staff_id, shift_id, event_type, occurred_at, note) VALUES
(2, NULL, 'CLOCK_IN',  '2026-11-04 10:00:00', 'Extra hours, no shift'),
(2, NULL, 'CLOCK_OUT', '2026-11-04 14:00:00', 'Extra hours, no shift');

-- After
SELECT s.staff_id, s.name,
       ROUND(SUM(TIMESTAMPDIFF(MINUTE, cin.occurred_at, cout.occurred_at)) / 60, 2) AS hours_worked
FROM TimeClockEvent AS cin
JOIN TimeClockEvent AS cout ON (cin.shift_id = cout.shift_id)
JOIN Staff AS s ON (cin.staff_id = s.staff_id)
WHERE cin.event_type = 'CLOCK_IN' AND cout.event_type = 'CLOCK_OUT'
  AND cin.occurred_at >= '2026-11-02' AND cin.occurred_at < '2026-11-09'
GROUP BY s.staff_id, s.name ORDER BY s.name;


ROLLBACK;