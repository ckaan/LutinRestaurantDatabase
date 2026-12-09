-- =====================================================================
-- security_revoke.sql: the owner takes privileges back from the manager 
-- =====================================================================

USE restaurant_ops;


REVOKE INSERT ON restaurant_ops.Reservation FROM 'manager_user'@'localhost' CASCADE;

REVOKE INSERT, GRANT OPTION ON restaurant_ops.Reservation FROM 'manager_user'@'localhost';
REVOKE EXECUTE, GRANT OPTION ON PROCEDURE restaurant_ops.place_order FROM 'manager_user'@'localhost';
