-- =====================================================================
-- security_server.sql: tests the server's privileges 
-- =====================================================================

USE restaurant_ops;

-- what the server has
SHOW GRANTS;


SELECT staff_id, name, role_name FROM Staff WHERE restaurant_id = 1;


SELECT order_id, channel, status FROM OpenOrders WHERE restaurant_id = 1;


SELECT name, start_at, end_at FROM EmployeeSchedule WHERE staff_id = 2;


INSERT INTO Reservation (table_id, customer_id, reserved_for, party_size)
VALUES (3, 1, '2026-11-25 18:00:00', 2);


CALL place_order(1, 'IN_PERSON', 3, 1, 6, 1);


SELECT name, phone FROM Staff;


SELECT * FROM Staff;


SELECT * FROM PayRecord;


UPDATE MenuItem SET price = 0.01 WHERE menu_item_id = 3;


INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price) VALUES (1, 9, 3, 1, 18.00);


DELETE FROM CustomerOrder WHERE order_id = 1;


GRANT SELECT ON restaurant_ops.MenuItem TO 'manager_user'@'localhost';
