-- =====================================================================
-- security_manager.sql: the manager gives privileges to the server, then tests the manager's own privileges 
-- =====================================================================

USE restaurant_ops;

-- a server can see only the restaurant, name, and role of other staff, not their phone or email
GRANT SELECT (staff_id, restaurant_id, name, role_name) ON restaurant_ops.Staff TO 'server_user'@'localhost';

-- a server can read the menu, the tables, and customer names
GRANT SELECT ON restaurant_ops.MenuItem     TO 'server_user'@'localhost';
GRANT SELECT ON restaurant_ops.MenuCategory TO 'server_user'@'localhost';
GRANT SELECT ON restaurant_ops.DiningTable  TO 'server_user'@'localhost';
GRANT SELECT (customer_id, name) ON restaurant_ops.Customer TO 'server_user'@'localhost';

-- a server can read the two dashboards they use
GRANT SELECT ON restaurant_ops.OpenOrders       TO 'server_user'@'localhost';
GRANT SELECT ON restaurant_ops.EmployeeSchedule TO 'server_user'@'localhost';

-- a server can take bookings, and can place orders only through the procedure
GRANT SELECT, INSERT ON restaurant_ops.Reservation TO 'server_user'@'localhost';
GRANT EXECUTE ON PROCEDURE restaurant_ops.place_order TO 'server_user'@'localhost';

-- a server can update orders only through the view, not the table itself
GRANT SELECT, UPDATE ON restaurant_ops.HarbourOrders TO 'server_user'@'localhost';

SHOW GRANTS;

-- ---------------------------------------------------------------------
-- Manager tests
-- ---------------------------------------------------------------------


SELECT COUNT(*) AS pay_records FROM PayRecord;


UPDATE Shift SET notes = 'Changed by the manager' WHERE shift_id = 1;


DELETE FROM Staff WHERE staff_id = 6;


UPDATE PayRecord SET bonus = 1000 WHERE pay_record_id = 1;


DROP TABLE Review;
