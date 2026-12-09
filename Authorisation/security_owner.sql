-- =====================================================================
-- security_owner.sql: the owner gives privileges to the manager 
-- Run as owner_user
-- =====================================================================

USE restaurant_ops;

-- the manager can read everything, and can pass reading on to others
GRANT SELECT ON restaurant_ops.* TO 'manager_user'@'localhost' WITH GRANT OPTION;

-- the manager can change schedules, menu, and stock
GRANT INSERT, UPDATE ON restaurant_ops.Shift               TO 'manager_user'@'localhost';
GRANT INSERT, UPDATE ON restaurant_ops.SwapRequest         TO 'manager_user'@'localhost';
GRANT INSERT, UPDATE ON restaurant_ops.TimeOffRequest      TO 'manager_user'@'localhost';
GRANT INSERT, UPDATE ON restaurant_ops.StaffingRequirement TO 'manager_user'@'localhost';
GRANT INSERT, UPDATE ON restaurant_ops.MenuItem            TO 'manager_user'@'localhost';
GRANT INSERT         ON restaurant_ops.StockMovement       TO 'manager_user'@'localhost';

-- the manager can take bookings and place orders, and can pass these on to servers
GRANT INSERT ON restaurant_ops.Reservation TO 'manager_user'@'localhost' WITH GRANT OPTION;
GRANT EXECUTE ON PROCEDURE restaurant_ops.place_order TO 'manager_user'@'localhost' WITH GRANT OPTION;

-- the manager can read and change orders only through the Harbour Grill view
GRANT SELECT, UPDATE ON restaurant_ops.HarbourOrders TO 'manager_user'@'localhost' WITH GRANT OPTION;

-- what the owner has now
SHOW GRANTS;
