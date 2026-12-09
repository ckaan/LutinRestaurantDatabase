-- =====================================================================
-- CSC 370 Group 47 - Restaurant Management Database (Final)
-- transactions.sql: writes that go together run as one transaction (F-G1)
-- =====================================================================

USE restaurant_ops;

DROP PROCEDURE IF EXISTS place_order;
DROP PROCEDURE IF EXISTS fire_ticket;
DROP PROCEDURE IF EXISTS start_campaign;
DROP PROCEDURE IF EXISTS approve_swap;
DROP PROCEDURE IF EXISTS approve_time_off;
DROP PROCEDURE IF EXISTS cook_order;
DROP PROCEDURE IF EXISTS finish_order;
DROP PROCEDURE IF EXISTS book_table;

DELIMITER //

-- P1: place an order with two items

CREATE PROCEDURE place_order(IN p_restaurant INT, IN p_channel VARCHAR(20),
                             IN p_item1 INT, IN p_qty1 INT,
                             IN p_item2 INT, IN p_qty2 INT)
BEGIN
    DECLARE new_order INT;

    -- if any statement below fails, undo everything
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The order was not saved because one of the items had a problem' AS result;
    END;

    START TRANSACTION;

    INSERT INTO CustomerOrder (restaurant_id, channel, created_at)
    VALUES (p_restaurant, p_channel, '2026-11-08 13:00:00');

    SET new_order = LAST_INSERT_ID();

    INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price)
    VALUES (new_order, 1, p_item1, p_qty1, (SELECT price FROM MenuItem WHERE menu_item_id = p_item1));

    INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price)
    VALUES (new_order, 2, p_item2, p_qty2, (SELECT price FROM MenuItem WHERE menu_item_id = p_item2));

    COMMIT;
    SELECT 'The order was saved with its items' AS result, new_order AS order_id;
END//

-- P2: fire a kitchen ticket for two lines of an order

CREATE PROCEDURE fire_ticket(IN p_order INT, IN p_batch INT,
                             IN p_line1 INT, IN p_line2 INT)
BEGIN
    DECLARE new_ticket INT;
    DECLARE lines_updated INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The ticket was not sent because of an error' AS result;
    END;

    START TRANSACTION;

    INSERT INTO KitchenTicket (order_id, batch_no, created_at)
    VALUES (p_order, p_batch, '2026-11-08 13:05:00');

    SET new_ticket = LAST_INSERT_ID();

    UPDATE OrderItem
    SET ticket_id = new_ticket
    WHERE order_id = p_order
      AND line_no IN (p_line1, p_line2)
      AND ticket_id IS NULL;

    SET lines_updated = ROW_COUNT();

    IF lines_updated = 2 THEN
        COMMIT;
        SELECT 'The ticket was sent to the kitchen with 2 items' AS result;
    ELSE
        ROLLBACK;
        SELECT 'The ticket was not sent because both items were not found' AS result;
    END IF;
END//

-- P3: start a campaign with two menu items

CREATE PROCEDURE start_campaign(IN p_restaurant INT, IN p_name VARCHAR(100),
                                IN p_start DATE, IN p_end DATE,
                                IN p_item1 INT, IN p_item2 INT)
BEGIN
    DECLARE new_campaign INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The campaign was not saved because one of the items had a problem' AS result;
    END;

    START TRANSACTION;

    INSERT INTO Campaign (restaurant_id, name, start_date, end_date)
    VALUES (p_restaurant, p_name, p_start, p_end);

    SET new_campaign = LAST_INSERT_ID();

    INSERT INTO CampaignItem (campaign_id, menu_item_id) VALUES (new_campaign, p_item1);
    INSERT INTO CampaignItem (campaign_id, menu_item_id) VALUES (new_campaign, p_item2);

    COMMIT;
    SELECT 'The campaign was saved with its items' AS result, new_campaign AS campaign_id;
END//

-- P4: approve a shift swap

CREATE PROCEDURE approve_swap(IN p_swap INT, IN p_manager INT)
BEGIN
    DECLARE the_shift INT;
    DECLARE the_cover INT;
    DECLARE overlapping_shifts INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The swap was not approved because of an error' AS result;
    END;

    START TRANSACTION;

    SELECT shift_id, cover_staff_id INTO the_shift, the_cover
    FROM SwapRequest
    WHERE swap_id = p_swap AND status = 'PENDING';

    -- does the cover staff already have a shift at the same time?
    SELECT COUNT(*) INTO overlapping_shifts
    FROM Shift AS their_shift
    JOIN Shift AS swap_shift ON (their_shift.start_at < swap_shift.end_at
                                 AND swap_shift.start_at < their_shift.end_at)
    WHERE swap_shift.shift_id = the_shift
      AND their_shift.staff_id = the_cover;

    IF the_cover IS NULL THEN
        ROLLBACK;
        SELECT 'The swap was not approved because nobody covers the shift yet' AS result;
    ELSEIF overlapping_shifts > 0 THEN
        ROLLBACK;
        SELECT 'The swap was not approved because the cover staff already works at that time' AS result;
    ELSE
        UPDATE SwapRequest SET status = 'APPROVED', decided_by = p_manager WHERE swap_id = p_swap;
        UPDATE Shift SET staff_id = the_cover WHERE shift_id = the_shift;
        COMMIT;
        SELECT 'The swap was approved and the shift moved to the cover staff' AS result;
    END IF;
END//

-- P5: approve a time-off request

CREATE PROCEDURE approve_time_off(IN p_request INT, IN p_manager INT)
BEGIN
    DECLARE the_staff INT;
    DECLARE first_day DATE;
    DECLARE last_day DATE;
    DECLARE shifts_on_those_days INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The time off was not approved because of an error' AS result;
    END;

    START TRANSACTION;

    SELECT staff_id, start_date, end_date INTO the_staff, first_day, last_day
    FROM TimeOffRequest
    WHERE request_id = p_request AND status = 'PENDING';

    SELECT COUNT(*) INTO shifts_on_those_days
    FROM Shift
    WHERE staff_id = the_staff
      AND DATE(start_at) BETWEEN first_day AND last_day;

    IF the_staff IS NULL THEN
        ROLLBACK;
        SELECT 'The time off was not approved because the request is not pending' AS result;
    ELSEIF shifts_on_those_days > 0 THEN
        ROLLBACK;
        SELECT 'The time off was not approved because the staff member has a shift on those days' AS result;
    ELSE
        UPDATE TimeOffRequest SET status = 'APPROVED', decided_by = p_manager WHERE request_id = p_request;
        COMMIT;
        SELECT 'The time off was approved' AS result;
    END IF;
END//

-- P6: start cooking an order

CREATE PROCEDURE cook_order(IN p_order INT)
BEGIN
    DECLARE orders_updated INT;
    DECLARE ingredients_short INT;
    DECLARE locked_ingredients INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The order was not started because of an error' AS result;
    END;

    START TRANSACTION;

    -- F-G2: lock the ingredients of this order first, so a second cook waits here
    -- until this transaction ends, and then sees the stock this one took out
    SELECT COUNT(*) INTO locked_ingredients
    FROM InventoryItem
    WHERE inventory_item_id IN (SELECT r.inventory_item_id
                                FROM OrderItem AS oi
                                JOIN RecipeLine AS r ON (oi.menu_item_id = r.menu_item_id)
                                WHERE oi.order_id = p_order)
    FOR UPDATE;

    UPDATE CustomerOrder
    SET status = 'CONFIRMED', started_at = '2026-11-08 13:10:00'
    WHERE order_id = p_order AND status = 'PENDING';

    SET orders_updated = ROW_COUNT();

    -- one CONSUME movement for each ingredient of each line
    INSERT INTO StockMovement (inventory_item_id, movement_type, quantity_delta, reason, occurred_at)
    SELECT r.inventory_item_id, 'CONSUME', -(r.qty_per_serving * oi.quantity),
           CONCAT('Order ', p_order), '2026-11-08 13:10:00'
    FROM OrderItem AS oi
    JOIN RecipeLine AS r ON (oi.menu_item_id = r.menu_item_id)
    WHERE oi.order_id = p_order;

    -- ingredients of this order that are now below 0
    SELECT COUNT(*) INTO ingredients_short
    FROM (SELECT s.inventory_item_id
          FROM StockMovement AS s
          WHERE s.inventory_item_id IN (SELECT r.inventory_item_id
                                        FROM OrderItem AS oi
                                        JOIN RecipeLine AS r ON (oi.menu_item_id = r.menu_item_id)
                                        WHERE oi.order_id = p_order)
          GROUP BY s.inventory_item_id
          HAVING SUM(s.quantity_delta) < 0) AS short_list;

    IF orders_updated = 0 THEN
        ROLLBACK;
        SELECT 'The order was not started because it is not pending' AS result;
    ELSEIF ingredients_short > 0 THEN
        ROLLBACK;
        SELECT 'The order was not started because there is not enough stock' AS result;
    ELSE
        COMMIT;
        SELECT 'The order was started and its ingredients were taken out of stock' AS result;
    END IF;
END//

-- P7: finish an order

CREATE PROCEDURE finish_order(IN p_order INT, IN p_payment VARCHAR(20), IN p_tip DECIMAL(10,2))
BEGIN
    DECLARE items_not_sent INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The order was not finished because of an error' AS result;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO items_not_sent
    FROM OrderItem
    WHERE order_id = p_order AND ticket_id IS NULL;

    IF items_not_sent > 0 THEN
        ROLLBACK;
        SELECT 'The order was not finished because some items were never sent to the kitchen' AS result;
    ELSE
        UPDATE KitchenTicket
        SET status = 'READY', completed_at = '2026-11-08 13:30:00'
        WHERE order_id = p_order;

        UPDATE CustomerOrder
        SET status = 'FULFILLED', finished_at = '2026-11-08 13:30:00',
            payment_type = p_payment, tip = p_tip
        WHERE order_id = p_order;

        COMMIT;
        SELECT 'The order was finished and paid' AS result;
    END IF;
END//

-- P8: book a table (F-G2)

CREATE PROCEDURE book_table(IN p_table INT, IN p_customer INT,
                            IN p_time DATETIME, IN p_party INT)
BEGIN
    DECLARE locked_tables INT;
    DECLARE close_bookings INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'The table was not booked because of an error' AS result;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO locked_tables
    FROM DiningTable
    WHERE table_id = p_table
    FOR UPDATE;

    SELECT COUNT(*) INTO close_bookings
    FROM Reservation
    WHERE table_id = p_table
      AND status IN ('BOOKED', 'SEATED')
      AND reserved_for > p_time - INTERVAL 2 HOUR
      AND reserved_for < p_time + INTERVAL 2 HOUR;

    IF close_bookings > 0 THEN
        ROLLBACK;
        SELECT 'The table was not booked because it already has a booking within 2 hours' AS result;
    ELSE
        INSERT INTO Reservation (table_id, customer_id, reserved_for, party_size)
        VALUES (p_table, p_customer, p_time, p_party);
        COMMIT;
        SELECT 'The table was booked' AS result;
    END IF;
END//

DELIMITER ;


-- ---------------------------------------------------------------------
-- Tests
-- ---------------------------------------------------------------------

-- Before: how many rows there are now
SELECT (SELECT COUNT(*) FROM CustomerOrder) AS orders,
       (SELECT COUNT(*) FROM OrderItem)     AS order_items,
       (SELECT COUNT(*) FROM KitchenTicket) AS tickets,
       (SELECT COUNT(*) FROM Campaign)      AS campaigns,
       (SELECT COUNT(*) FROM CampaignItem)  AS campaign_items;

-- P1 good: 2 Burgers and 1 Cheesecake at Harbour Grill
CALL place_order(1, 'IN_PERSON', 3, 2, 6, 1);

-- P1 bad: the second item (Chicken Doner Wrap) is from Kebab Corner, so trigger T1 stops it
-- the first item and the order must also be undone
CALL place_order(1, 'IN_PERSON', 3, 1, 9, 1);

-- P2 good: order 9 has lines 1 and 2 without a ticket
CALL fire_ticket(9, 1, 1, 2);

-- P2 bad: order 7 has no line 5, so only 1 line is updated and the ticket is undone
CALL fire_ticket(7, 1, 1, 5);

-- P3 good: a dessert campaign with Cheesecake and Brownie
CALL start_campaign(1, 'Dessert Week', '2026-11-15', '2026-11-22', 6, 7);

-- P3 bad: menu item 999 does not exist, so the foreign key stops it
CALL start_campaign(1, 'Broken Campaign', '2026-11-15', '2026-11-22', 6, 999);

-- P4 good: swap 1 (Ben's shift 5 on Nov 11, Chloe covers; Chloe has no shift then)
CALL approve_swap(1, 1);

-- P4 bad: a new swap where Chloe covers Ben's shift 1 (Nov 9, 11:00-19:00),
-- but Chloe already works shift 2 (Nov 9, 17:00-23:00)
INSERT INTO SwapRequest (swap_id, shift_id, cover_staff_id, created_at) VALUES (4, 1, 3, '2026-11-08 09:00:00');
CALL approve_swap(4, 1);

-- P5 good: Chloe's time off on Dec 20-24 (no shifts then)
CALL approve_time_off(1, 1);

-- P5 bad: a new request from Chloe for Nov 9, but she works shift 2 that day
INSERT INTO TimeOffRequest (request_id, staff_id, start_date, end_date, hours, created_at) VALUES (4, 3, '2026-11-09', '2026-11-09', 6.00, '2026-11-08 09:00:00');
CALL approve_time_off(4, 1);

-- P6 good: order 20 (1 Burger) is pending and there is enough stock
CALL cook_order(20);

-- P6 bad: an order for 3 Fish and Chips needs 0.6 kg of cod, but only 0.2 kg is left
INSERT INTO CustomerOrder (order_id, restaurant_id, channel, created_at) VALUES (960, 1, 'PHONE', '2026-11-08 13:00:00');
INSERT INTO OrderItem (order_id, line_no, menu_item_id, quantity, unit_price) VALUES (960, 1, 4, 3, 22.00);
CALL cook_order(960);

-- P7 good: order 21 has all its items on ticket 10
CALL finish_order(21, 'CARD', 5.00);

-- P7 bad: order 20 has an item that was never sent to the kitchen
CALL finish_order(20, 'CASH', 0.00);

-- P8 good: table 2 on Nov 20 at 19:00 is free
CALL book_table(2, 1, '2026-11-20 19:00:00', 4);

-- P8 bad: the same table 30 minutes later is too close to the booking above
CALL book_table(2, 2, '2026-11-20 19:30:00', 2);


SELECT COUNT(*) AS table2_bookings_nov20
FROM Reservation
WHERE table_id = 2 AND DATE(reserved_for) = '2026-11-20';

-- After
SELECT (SELECT staff_id FROM Shift WHERE shift_id = 5)              AS shift5_staff,
       (SELECT staff_id FROM Shift WHERE shift_id = 1)              AS shift1_staff,
       (SELECT status FROM SwapRequest WHERE swap_id = 4)           AS swap4,
       (SELECT status FROM TimeOffRequest WHERE request_id = 1)     AS timeoff1,
       (SELECT status FROM TimeOffRequest WHERE request_id = 4)     AS timeoff4,
       (SELECT status FROM CustomerOrder WHERE order_id = 20)       AS order20,
       (SELECT status FROM CustomerOrder WHERE order_id = 960)      AS order960,
       (SELECT status FROM CustomerOrder WHERE order_id = 21)       AS order21;

-- Stock
SELECT (SELECT COUNT(*) FROM StockMovement WHERE reason = 'Order 20')  AS order20_movements,
       (SELECT COUNT(*) FROM StockMovement WHERE reason = 'Order 960') AS order960_movements,
       (SELECT SUM(quantity_delta) FROM StockMovement WHERE inventory_item_id = 4) AS cod_left;

-- After
SELECT (SELECT COUNT(*) FROM CustomerOrder) AS orders,
       (SELECT COUNT(*) FROM OrderItem)     AS order_items,
       (SELECT COUNT(*) FROM KitchenTicket) AS tickets,
       (SELECT COUNT(*) FROM Campaign)      AS campaigns,
       (SELECT COUNT(*) FROM CampaignItem)  AS campaign_items;

-- The bad runs left nothing behind
SELECT (SELECT COUNT(*) FROM CustomerOrder AS o
        WHERE NOT EXISTS (SELECT * FROM OrderItem AS oi WHERE oi.order_id = o.order_id)) AS orders_without_items,
       (SELECT COUNT(*) FROM KitchenTicket AS t
        WHERE NOT EXISTS (SELECT * FROM OrderItem AS oi WHERE oi.ticket_id = t.ticket_id)) AS tickets_without_items,
       (SELECT COUNT(*) FROM Campaign WHERE name = 'Broken Campaign') AS broken_campaigns;


SHOW VARIABLES LIKE 'innodb_flush_log_at_trx_commit';