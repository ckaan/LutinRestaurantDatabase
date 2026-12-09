-- =====================================================================
-- security_server.sql: tests the server's privileges
-- =====================================================================

USE restaurant_ops;

-- what the server has
SHOW GRANTS;

-- OK: the server can read these 4 columns of Staff
SELECT staff_id, name, role_name FROM Staff WHERE restaurant_id = 1;

-- OK: the server can read the open orders dashboard
SELECT order_id, channel, status FROM OpenOrders WHERE restaurant_id = 1;

-- OK: the server can read the schedule dashboard
SELECT name, start_at, end_at FROM EmployeeSchedule WHERE staff_id = 2;

-- OK: the server can take a booking
INSERT INTO Reservation (table_id, customer_id, reserved_for, party_size)
VALUES (3, 1, '2026-11-25 18:00:00', 2);

-- OK: the server can place an order through the procedure
CALL place_order(1, 'IN_PERSON', 3, 1, 6, 1);

-- BAD: phone is not one of the columns the server can read 
SELECT name, phone FROM Staff;

-- BAD: * also asks for phone and email
SELECT * FROM Staff;

-- BAD: the server cannot see pay records
SELECT * FROM PayRecord;

-- BAD: the server cannot change menu prices 
UPDATE MenuItem SET price = 0.01 WHERE menu_item_id = 3;

-- BAD: the server cannot add order items directly, only through place_order 
INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price) VALUES (1, 9, 3, 1, 18.00);

-- BAD: the server cannot delete orders 
DELETE FROM CustomerOrder WHERE order_id = 1;

-- BAD: the server has no grant option, so it cannot give privileges to anyone 
GRANT SELECT ON restaurant_ops.MenuItem TO 'manager_user'@'localhost';

-- OK: update a Harbour Grill order through the view
UPDATE HarbourOrders SET tip = 4.00 WHERE order_id = 20;

-- OK but changes nothing: order 22 is Kebab Corner's, so the view cannot see it
UPDATE HarbourOrders SET tip = 4.00 WHERE order_id = 22;
SELECT ROW_COUNT() AS rows_changed;

-- BAD: moving the order to another restaurant breaks WITH CHECK OPTION 
UPDATE HarbourOrders SET restaurant_id = 2 WHERE order_id = 20;

-- BAD: the server has no privilege on the table itself 
UPDATE CustomerOrder SET tip = 4.00 WHERE order_id = 20;