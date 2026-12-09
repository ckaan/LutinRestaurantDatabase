-- =====================================================================
-- CSC 370 Group 47 - Restaurant Management Database 
-- security_setup.sql: make the 3 users 
-- =====================================================================

-- start fresh every time
DROP USER IF EXISTS 'owner_user'@'localhost';
DROP USER IF EXISTS 'manager_user'@'localhost';
DROP USER IF EXISTS 'server_user'@'localhost';

CREATE USER 'owner_user'@'localhost'   IDENTIFIED BY 'owner370';
CREATE USER 'manager_user'@'localhost' IDENTIFIED BY 'manager370';
CREATE USER 'server_user'@'localhost'  IDENTIFIED BY 'server370';

-- root gives the owner everything in the restaurant database,
-- and lets the owner give privileges to others
GRANT ALL PRIVILEGES ON restaurant_ops.* TO 'owner_user'@'localhost' WITH GRANT OPTION;


SHOW GRANTS FOR 'owner_user'@'localhost';


-- a view of Harbour Grill's orders only; WITH CHECK OPTION stops a row from being moved out of the view
CREATE OR REPLACE VIEW restaurant_ops.HarbourOrders AS
SELECT order_id, restaurant_id, status, payment_type, tip
FROM restaurant_ops.CustomerOrder
WHERE restaurant_id = 1
WITH CHECK OPTION;