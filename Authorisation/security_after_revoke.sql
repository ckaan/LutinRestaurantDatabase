-- =====================================================================
-- security_after_revoke.sql: what the server can still do after
-- the owner revoked the manager's privileges 
-- =====================================================================

USE restaurant_ops;

SHOW GRANTS;


INSERT INTO Reservation (table_id, customer_id, reserved_for, party_size)
VALUES (3, 2, '2026-11-26 18:00:00', 2);

CALL place_order(1, 'IN_PERSON', 6, 1, 7, 1);
