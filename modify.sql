-- =====================================================================
-- CSC 370 Group 47 - Restaurant Management Database 
-- modify.sql: INSERT, UPDATE, and DELETE with complex conditions
-- (Sprint 2 feedback). 
-- =====================================================================

USE restaurant_ops;

START TRANSACTION;


-- Before: shifts in the week of Nov 16-22
SELECT COUNT(*) AS shifts_nov16_before
FROM Shift
WHERE start_at >= '2026-11-16' AND start_at < '2026-11-23';

INSERT INTO Shift (staff_id, start_at, end_at, notes)
SELECT sh.staff_id, sh.start_at + INTERVAL 7 DAY, sh.end_at + INTERVAL 7 DAY, 'Copied from last week'
FROM Shift AS sh
WHERE sh.start_at >= '2026-11-09' AND sh.start_at < '2026-11-16'
  AND NOT EXISTS (SELECT *
                  FROM TimeOffRequest AS t
                  WHERE t.staff_id = sh.staff_id
                    AND t.status = 'APPROVED'
                    AND t.start_date <= '2026-11-22'
                    AND t.end_date >= '2026-11-16');

-- After: 5 shifts copied; Ben's 2 shifts are not copied, because he has approved time off on Nov 20-21
SELECT s.name, sh.start_at, sh.notes
FROM Shift AS sh
JOIN Staff AS s ON (sh.staff_id = s.staff_id)
WHERE sh.start_at >= '2026-11-16' AND sh.start_at < '2026-11-23'
ORDER BY sh.start_at;

-- ---------------------------------------------------------------------
-- M2: UPDATE with a subquery
-- Hide the menu items that have an ingredient with fewer than 2 servings left in stock
-- ---------------------------------------------------------------------

-- Before
SELECT name, is_available FROM MenuItem WHERE name IN ('Fish and Chips', 'Brownie', 'Burger');

UPDATE MenuItem
SET is_available = FALSE
WHERE menu_item_id IN (SELECT r.menu_item_id
                       FROM RecipeLine AS r
                       JOIN KitchenStock AS k ON (r.inventory_item_id = k.inventory_item_id)
                       WHERE k.current_stock < 2 * r.qty_per_serving);

-- After: Fish and Chips (cod) and Brownie (chocolate) are hidden, Burger is not
SELECT name, is_available FROM MenuItem WHERE name IN ('Fish and Chips', 'Brownie', 'Burger');

-- ---------------------------------------------------------------------
-- M3: DELETE with a subquery on the same table


-- Before
SELECT COUNT(*) AS no_shows_before FROM Reservation WHERE status = 'NO_SHOW';

-- M3 wrong: MySQL does not allow the subquery to read the same table
-- that the DELETE changes (error 1093)
DELETE FROM Reservation
WHERE status = 'NO_SHOW'
  AND customer_id IN (SELECT customer_id
                      FROM Reservation
                      WHERE status = 'NO_SHOW'
                      GROUP BY customer_id
                      HAVING COUNT(*) >= 2);


-- calculates it first and saves it as a temporary table
DELETE FROM Reservation
WHERE status = 'NO_SHOW'
  AND customer_id IN (SELECT customer_id
                      FROM (SELECT customer_id
                            FROM Reservation
                            WHERE status = 'NO_SHOW'
                            GROUP BY customer_id
                            HAVING COUNT(*) >= 2) AS repeat_no_shows);

-- After: customer 3's 2 no-shows are deleted
SELECT COUNT(*) AS no_shows_after FROM Reservation WHERE status = 'NO_SHOW';

ROLLBACK;
