
<!-- ===================== COVER PAGE ===================== -->
 
<p align="center">
  <br><br>
  <b>CSC 370: Database Systems</b><br>
  University of Victoria · Fall 2026
  <br><br><br>
</p>
<h1 align="center">Restaurant Management Database</h1>
<h3 align="center">Design Document: Sprint 2 (Querying the Database)</h3>
 
<p align="center">
  <br><br>
  <b>Group 47</b><br>
  Caner Kaan Balseven V01074078<br>
  <br><br>
  <b>TA-Client:</b> Nikhil Partap Singh Dhillon <br>
  <b>Instructor:</b> Sean Chester
  <br><br>
  <b>Current version:</b> 3.0 · Sprint 2 · November 8, 2026
  <br><br>
</p>
### Version History
 
| Version | Sprint | Date | Commit | Summary |
|---|---|---|---|---|
| 1.0 | Project Kickoff | October 4, 2026 | [3e80d50](https://github.com/ckaan/LutinRestaurantDatabase/tree/3e80d5078ac2d8ac66e3346d299b412badb4e019) | Requirements, first ERD (16 entity sets, 21 relationships), relational schema (18 relations), keys, FDs, BCNF decompositions D1–D2, `schema.sql` |
| 2.0 | Sprint 1 | October 18, 2026 | see Brightspace submission | Complete ERD (29 entity sets, 35 relationships, (min, max)), inheritance and weak entity sets, 31 relations, decompositions D1–D8, 3NF/4NF checks, projected FDs and minimal bases, schema.sql with foreign keys and NOT NULL |
| 3.0 | Sprint 2 | November 8, 2026 | [7d0a1bb](https://github.com/ckaan/LutinRestaurantDatabase/tree/7d0a1bb397af3b6f4341f48c43346c662d8fb359) | 51 query requirements with RA and SQL; `seed.sql` for two restaurants with a rule check and 62 constraint tests; 34 CHECK constraints, 6 triggers, 4 views; every key, foreign key, CHECK, and trigger rule in RA (124 rules); isa styles and Batini check; ERD fixed to match the DDL |
| 4.0 | Final Submission | [due date] | see Brightspace submission | 8 transactions in stored procedures with ROLLBACK, undo/redo logs and recovery, row locks for isolation, READ ONLY dashboards; 3 MySQL users with table, column, view, and procedure privileges and a REVOKE test; 20,000-order test data, 3 B+-tree indexes with EXPLAIN before and after, I/O costs, and 3 query plans with size estimates; NULL tests for every NOT IN, COUNT/AVG, and nullable join |
 
<div style="page-break-after: always;"></div>
---
 
- [1. Project Background]
- [2. Final Submission Goals]
  - [2.1 Goals and Success Criteria]
  - [2.2 Missed Goals and Past Goals]
  - [2.3 Competency Mapping]
- [3. Requirements]
- [4. Entity-Relationship Diagram]
  - [4.1 Staff and Labour]
  - [4.2 Menu and Inventory]
  - [4.3 Front of House]
  - [4.4 Marketing and Analytics]
  - [4.5 Requirement ↔ ERD Checklist]
  - [4.6 Inheritance: Three Styles Compared]
  - [4.7 ERD Quality: Batini Criteria]
- [5. Relational Schema]
- [6. Keys]
- [7. Functional Dependencies and BCNF]
  - [7.1 Functional Dependencies]
  - [7.2 BCNF Decompositions]
  - [7.3 BCNF Verification]
  - [7.5 Third Normal Form and Dependency Preservation]
  - [7.6 Fourth Normal Form and Multivalued Dependencies]
  - [7.7 Projecting FDs and Minimal Bases]
- [8. SQL Queries as Requirements]
  - [8.1 Query Requirements]
  - [8.2 SQL Features Used]
  - [8.3 Constraints in Relational Algebra]
  - [8.4 Transactions, Recovery, and Isolation]
  - [8.5 User Authorisation]
  - [8.6 Indexes and Query Plans]
  - [8.7 NULL Tests]
- [9. Implementation]
- [10. Known Limitations]
- [11. Use of Generative AI and Prior Work]
- [12. References]
----
 
## 1. Project Background
 
During an entrepreneurship co-op term, I built a restaurant management platform. It has 4 dashboard (Owner, Employee, Order-system, Kitchen Display). It ran on PostgreSQL through Prisma ORM, and its schema grew organically while we built features quickly. As a result, the original schema has several design problems: attributes copied between tables, derived values stored as data, JSON blobs instead of relations, missing foreign keys, and money stored as floating-point numbers. The main idea of the project is having meaningful data points which will be used to calculate some statistical or meaningful data/result to improve small and mid size restaurants by inserting recommendations to manager/owner. However, applying those recommendations are up to the owner/manager. 
 
This project redesigns that database properly, the way it should be done in industry, using the methods of CSC 370:
 
1. Write the requirements.
2. Build a conceptual schema as an ERD with identifiers and multiplicities.
3. Map the ERD to a relational schema.
4. Identify the functional dependencies and keys.
5. Normalize to BCNF.
6. Implement the result in MySQL with hand-written DDL.
The original application has about 35 Prisma models. Sprint 1 completed the design for all parts of the system, and Sprint 2 turned it into tested queries, constraints, views, and triggers. The Final submission makes the database safe and fast for real use: transactions, recovery, and isolation; users with only the privileges they need; and indexes and query plans tested on 20,000 orders.
 
## 2. Final Submission Goals

**Final Submission: Transactions, Security, and Query Performance.** Course-level targets: **Back-end Engineering** (ACID transactions, recovery, isolation, and user authorisation), **DA** (analysing query algorithms and NULL behaviour), and **Data Modelling, Level 3** (evaluating the schema's weaknesses).

These goals were planned at the end of Sprint 2 (version 3.0, Section 11) and updated after the lectures on ACID Properties, Atomic Transactions, Logging & Recovery, Isolation, User Authorisation, the External Memory Model, B+-Tree Indexes, and Logical and Physical Query Plans. Two goals from that plan were dropped, and the isolation goal was merged into F-G1 (Section 2.2).

### 2.1 Goals and Success Criteria

| Goal | From | Limitation it fixes | Competency | Success criterion (measurable) | Status | Evidence |
|---|---|---|---|---|---|---|
| **F-G1.** Use transactions for writes that go together, show how the log saves them after a crash, and stop two transactions from breaking each other | New | When I add a new order, kitchen ticket, or campaign, the parent row goes in first and the items come after, so for a short time it has no items (Section 10, item 2). I also trusted MySQL to keep committed orders after a crash without showing how, and two hosts could book the same table for overlapping times | BE L1: ensures a database never enters an inconsistent state (ACID Properties, Atomic Transactions, Logging & Recovery, Isolation) | At least **3** transactions in `transactions.sql`, each run with good data (it commits) and with one bad row (it rolls back and adds no new rows). Each one runs in a small procedure that does ROLLBACK when there is an error, because MySQL does not undo the earlier statements by itself. For the place-an-order transaction, the undo log, redo log, and undo/redo log, and the recovery after a crash at **3** points. For isolation, the two check-then-write procedures (P6 `cook_order`, P8 `book_table`) lock their row with SELECT ... FOR UPDATE, so two cooks or two hosts cannot both pass the check (shown as a schedule that is not conflict-serialisable), and the dashboard queries run as READ ONLY transactions | **Met** | **8** procedures (P1–P8), one in every module: **8/8** good runs commit, **8/8** bad runs roll back, and the last check finds 0 orders without items, 0 tickets without items, and 0 broken campaigns (`transactions.sql`, `transactions_output.txt`). Undo, redo, and undo/redo logs with recovery at 3 points (Section 8.4). P6 and P8 lock their row: a booking 30 minutes after another is refused, and an order needing more cod than is left is refused. A write in a READ ONLY transaction fails (`view_output.txt`). `innodb_flush_log_at_trx_commit = 1` |
| **F-G2.** Give each user only the access they need | New | Any user could read and change any table and column, and only the app filtered by restaurant (Section 10, item 1) | BE: Basic Security (User Authorisation) | **3** MySQL users (owner, manager, server) with GRANTs on tables, views, and single columns. The owner gives the manager WITH GRANT OPTION, and the manager grants to the server. All statements they should not be able to run fail, and all allowed ones work. A grant diagram before and after a REVOKE, showing what MySQL does with the privileges the manager already gave away | **Met** | 6 files in `Authorisation/`. **7/7** allowed statements work, **10/10** denied statements fail ("command denied"), and REVOKE ... CASCADE is a syntax error in MySQL, so **11** errors in total (`security_output.txt`). The server can read staff names but not phone or email (column privileges), and can only add orders through `place_order`. After the owner revokes the manager, the server **keeps** what the manager gave it (Section 8.5) |
| **F-G3.** Make the most used queries faster, and explain why with I/O costs and query plans | New | The only indexes were the ones MySQL makes for keys and foreign keys, so a date filter read the whole table. The sample data was also too small for an index to matter | DA: Analysing Query Algorithms (External Memory Model, B+-Tree Indexes, Logical and Physical Query Plans) | A script that makes at least **10,000** orders. At least **5** queries with EXPLAIN before and after B+-tree indexes, with fewer rows read after. The block I/Os of a table scan vs. the index for each one. At least **3** join queries with the selections pushed down and the size of each step estimated with T(R) and V(R, x), compared with the real counts | **Met** | `Indexes/big_data.sql` makes 20,000 orders, 40,000 order items, and 6,300 shifts. **5/5** queries read fewer rows after 3 indexes (for example 20,242 → 912 and 10,023 → 111), and EXPLAIN's rows match the real counts. One query (DATE(created_at)) cannot use the index until it is rewritten as a range. I/O: 97 pages for a table scan vs. 3–11 with the index. 3 query plans: pushing the selections down makes the intermediate results 6–37 times smaller, and the estimates are within 10% of the real counts (`index_output.txt`, Section 8.6) |
| **F-G4.** Check what NULLs do to my query results | New | My queries were only tested on rows with no NULLs in the columns they compare, but NOT IN, COUNT, AVG, GROUP BY, and joins act differently when there is a NULL | DA: SQL Queries (NULLs) | For **every** query that uses NOT IN, COUNT/AVG on a column that can be NULL, or a join on a column that can be NULL, one test row with a NULL and the result before and after. If a result changes, the query is fixed or the problem is explained | **Met** | The 6 NOT IN queries (Q12, Q14, Q21, Q28, Q30, Q44) are safe: their subquery columns refuse NULL (6/6 errors). NOT IN on a nullable column finds 0 rows instead of 1, and NOT EXISTS fixes it. 6 queries change with a NULL row (Q8, Q20, Q24, Q29, Q33, Q34): 5 fixed, 1 explained (`Nulls/null_tests.sql`, `null_tests_output.txt`, Section 8.7) |
| **F-G5.** Find other limitations in the database | New | Section 10 only listed the limitations I already knew about | DM L3: systematically evaluates strengths and weaknesses of a schema | At least **1** new limitation for each of the 4 modules in Section 10, each with a fix or a reason why it is kept | **Met** | **7** new limitations in Section 10 (items 3–9): Staff and Labour 3, Menu and Inventory 1, Front of House 2, Marketing and Analytics 1. Most were found while testing F-G1 to F-G4 |

**Note:** These goals may change. I am aiming to meet about 80% of them in this submission.

**Result:** **5 of 5** goals met.

**Module coverage.** Every lecture since Sprint 2 has at least one goal:

| Module / lecture | Goal | How it is measured |
|---|---|---|
| ACID Properties, Atomic Transactions | F-G1 | 8 procedures; they commit with good data and roll back with bad data, so no new rows are added |
| Logging & Recovery | F-G1 | Undo, redo, and undo/redo log for one transaction; recovery after a crash at 3 points |
| Isolation | F-G1 | A schedule shown not to be conflict-serialisable; FOR UPDATE in P6 and P8 with tests; a write inside a READ ONLY transaction fails |
| User Authorisation | F-G2 | 3 users; table, view, column, and procedure GRANTs; WITH GRANT OPTION; grant diagram before and after a REVOKE |
| External Memory Model, B+-Tree Indexes | F-G3 | 5 queries with EXPLAIN before and after; block I/Os of a table scan vs. the index |
| Logical and Physical Query Plans | F-G3 | 3 plans with selections pushed down; size estimates with T(R) and V(R, x) compared with real counts |
| SQL Queries (remaining lessons) | F-G4 | Every NOT IN query, every COUNT/AVG on a nullable column, and every join on a nullable column tested with a NULL row |
| Improving Conceptual Designs | F-G5 | At least 1 new limitation per module in Section 10 |

### 2.2 Missed Goals and Past Goals

**Missed goals (Final):** none. All 5 goals are met.

**Changes to the plan from Sprint 2 (version 3.0, Section 11)**

| Goal in the Sprint 2 plan | What happened | Why |
|---|---|---|
| Choose an isolation level (was F-G2) | **Merged into F-G1** | The isolation work is in the same procedures as the transactions (P6, P8), so it is measured together. The live demo in two MySQL windows was replaced by the locks in the procedures and their tests |
| Answer Kickoff questions 3 and 4 (was F-G5, from S2-G8) | **Dropped** | The TA-client did not ask for more detail on these questions, and every decomposition D1–D8 in Section 7.2 already names the FD that causes the problem and the anomaly it removes. The time went to the new modules (transactions, authorisation, indexes, query plans), which change the database and the code |
| Fix the ERD gaps from the Batini check (was F-G6, from S2-G7) | **Dropped** | The (min, max) values are already in the relationship tables in Sections 4.1–4.4, and the ERD figure matches the DDL (fixed in Sprint 2). Redrawing the figure would not change the schema or any query. It stays in Section 4.7 as a known readability gap |
| SQL injection test with placeholders (part of the old security goal) | **Dropped** | It is not covered in the User Authorisation lecture. The goal now follows the lecture: column privileges, WITH GRANT OPTION, and REVOKE |

**Past goals (Sprint 2, version 3.0)**

| Sprint 2 goal | Status at Sprint 2 | Status now |
|---|---|---|
| S2-G1 to S2-G7 | Met | Still met; the Final builds on them (the triggers from S2-G6 stop the bad rows in P1, and the views from S2-G5 are what the server user may read) |
| S2-G8: Kickoff questions 3 and 4 | Not met | Dropped (see above) |

### 2.3 Competency Mapping

**Final submission (new)**

| Competency bullet | Covered by |
|---|---|
| BE L1: Ensures a database never enters an inconsistent state | F-G1 (transactions with ROLLBACK, row locks), Section 8.4 |
| BE: Understands ACID properties and recovery from a crash | F-G1 (undo, redo, and undo/redo logs, recovery at 3 points), Section 8.4 |
| BE: Chooses isolation levels and handles concurrent transactions | F-G1 (conflict-serialisability, SELECT ... FOR UPDATE, READ ONLY), Section 8.4 |
| BE: Basic security: gives users only the privileges they need | F-G2 (GRANT on tables, columns, views, and procedures; REVOKE), Section 8.5 |
| DA: Analyses the cost of a query in the External Memory model | F-G3 (block I/Os of a table scan vs. a B+-tree index), Section 8.6 |
| DA: Uses indexes and query plans to make queries faster | F-G3 (EXPLAIN before and after, logical plans with selections pushed down, size estimates), Section 8.6 |
| DA: Writes queries that are correct when the data has NULLs | F-G4 (NOT IN vs. NOT EXISTS, COALESCE, COUNT/AVG with NULLs), Section 8.7 |
| DM L3: Systematically evaluates strengths and weaknesses of a schema | F-G5 (7 new limitations in Section 10) |

**Sprint 2 and Sprint 1 (kept)**

---
## 3. Requirements
 
The requirements are grouped into the four parts of the system. For each part, the left column lists what the system must let people do, and the right column lists the data the database must store to support it. The ERD in Section 4 shows the entity sets and relationships those data requirements produced.
 
### 3.1 Staff and Labour
 
<table>
<tr><th>Requirements / Features</th><th>Corresponding Data Requirements</th></tr>
<tr>
<td valign="top">
<ul>
<li>Several restaurants use the same system, each seeing only its own data</li>
<li>Managers create roles (Server, Line Cook, …) and assign each to a department</li>
<li>Managers add, edit, and deactivate staff</li>
<li>Show which department each staff member works in</li>
<li>Staff are paid either hourly or with a monthly salary</li>
<li>Staff log in to the app; new accounts must reset their password</li>
<li>Managers schedule shifts</li>
<li>Staff view their own schedule</li>
<li>Staff offer a shift for a swap</li>
<li>A coworker volunteers to cover an offered shift</li>
<li>Managers approve or deny swaps</li>
<li>Staff clock in and out of their shifts and log their breaks</li>
<li>Staff request time off; managers approve or reject it</li>
<li>Calculate each staff member's pay for a pay period, including bonuses and deductions</li>
<li>Managers set how many staff each department needs for a time slot</li>
<li>Warn when a shift has fewer staff than needed</li>
</ul>
</td>
<td valign="top">
<ul>
<li>Restaurants with id's</li>
<li>Roles of each restaurant, with their department</li>
<li>Staff with id's, contact details, hire date, and active status</li>
<li>Hourly staff with their hourly rate; salaried staff with their monthly salary</li>
<li>Login credentials for staff who use the app</li>
<li>Shifts: who works, start and end time</li>
<li>Swap requests: which shift, who covers, who decided, status</li>
<li>Time clock events: who, which shift, event type, time</li>
<li>Time-off requests: who, dates, hours, reason, who decided, status</li>
<li>Pay records: who, pay period, hours worked, rate at that time, bonus, deductions</li>
<li>Staffing requirements: date, time slot, department, number of staff needed</li>
</ul>
</td>
</tr>
</table>
### 3.2 Menu and Inventory
 
<table>
<tr><th>Requirements / Features</th><th>Corresponding Data Requirements</th></tr>
<tr>
<td valign="top">
<ul>
<li>Show the menu grouped by category, in a chosen order</li>
<li>Managers add, edit, and hide menu items and change prices</li>
<li>Define a recipe for each dish</li>
<li>Calculate the ingredient cost of a dish</li>
<li>Log supplier deliveries with their cost</li>
<li>Log waste and stock-count adjustments</li>
<li>Deduct ingredients when dishes are sold</li>
<li>Show the current stock of each ingredient</li>
<li>Warn when stock falls below the par level</li>
<li>Suggest when to reorder, using the supplier's lead time</li>
</ul>
</td>
<td valign="top">
<ul>
<li>Menu categories with display order</li>
<li>Menu items with price and availability</li>
<li>Inventory items with unit, par level, and lead time</li>
<li>Recipes: quantity of each ingredient per dish</li>
<li>Stock movements: type, amount, cost, reason, time</li>
</ul>
</td>
</tr>
</table>
### 3.3 Front of House
 
<table>
<tr><th>Requirements / Features</th><th>Corresponding Data Requirements</th></tr>
<tr>
<td valign="top">
<ul>
<li>Show the restaurant's tables by section</li>
<li>Customers reserve a table for a date and time</li>
<li>Prevent double-booking a table</li>
<li>Take orders in person, by phone, or online</li>
<li>Seat dine-in orders at a table and assign a server</li>
<li>Handle pickup and delivery orders, including Uber Eats</li>
<li>Add dishes to an order with notes ("no onions")</li>
<li>Send orders to the kitchen display as tickets, in one or more batches</li>
<li>Mark a ticket as priority and track it from new to ready</li>
<li>Track order status from pending to fulfilled</li>
<li>Record the payment type and tip</li>
<li>Calculate order totals</li>
<li>Measure how long orders take to prepare</li>
<li>Look up a returning customer's order history</li>
<li>Customers review an order</li>
</ul>
</td>
<td valign="top">
<ul>
<li>Dining tables with label, seats, and section</li>
<li>Customers with id's and a unique phone number</li>
<li>Reservations: who, which table, when, party size</li>
<li>Orders: restaurant, channel, status, payment, tip, timestamps</li>
<li>Dine-in details: table, server, party size</li>
<li>Delivery details: address, notes, courier, external reference</li>
<li>Kitchen tickets: which order, batch number, status, priority, timestamps</li>
<li>Order lines: dish, quantity, price at time of sale, notes, which ticket</li>
<li>Reviews: rating and comment, at most one per order</li>
</ul>
</td>
</tr>
</table>
### 3.4 Marketing and Analytics
 
<table>
<tr><th>Requirements / Features</th><th>Corresponding Data Requirements</th></tr>
<tr>
<td valign="top">
<ul>
<li>Managers create marketing campaigns with a budget and dates</li>
<li>A campaign promotes one or more menu items</li>
<li>Managers post announcements (info, warning, promo) to the staff dashboard</li>
<li>Hide announcements that are no longer active</li>
<li>Store the daily weather for each restaurant</li>
<li>Use sales, labour, and weather data to generate recommendations for the owner/manager</li>
<li>Show recommendations until they expire</li>
</ul>
</td>
<td valign="top">
<ul>
<li>Campaigns: restaurant, name, start and end date, budget</li>
<li>Which menu items each campaign promotes</li>
<li>Announcements: author (the restaurant comes from the author), message, type, active status, time</li>
<li>Weather observations: restaurant, date, max and min temperature, condition, precipitation</li>
<li>Insights: restaurant, title, message, type, created and expiry time</li>
</ul>
</td>
</tr>
</table>
 
---
 
## 4. Entity-Relationship Diagram
 
![Full ERD](figures/full_erd.jpg)
 
| Symbol | Meaning |
|---|---|
| Rectangle | Entity set |
| Ellipse | Attribute; an **underlined** attribute is the entity set's identifier |
| Diamond | Relationship; an ellipse attached to a diamond is a relationship attribute |
| Triangle (ISA) | Inheritance; the subclass gets the superclass identifier and adds its own attributes |
| "Weak Entity" label on a diamond | Identifying relationship of a weak entity set |
| Arrowhead into an entity set | "At most one" on that side of the relationship |
| No arrowhead | "Many" on that side |
| Arrowheads on both sides | One-one relationship |
 
The ERD figure shows multiplicity with arrowheads; the (min, max) participation of every relationship is given in the tables below. The values follow the requirements in Section 3 and match `schema.sql`:
- a foreign key that is NOT NULL gives **(1,1)** on that side
- a foreign key that can be NULL gives **(0,1)**
- the other side is **(0,n)**, unless a requirement says "at least one", which gives **(1,n)**
The diagram has **29 entity sets** (16 from the Kickoff + 13 new), **35 relationships**, and **2 isa hierarchies**. The two many-many relationships (*Uses* and *Promotes*) become the mapping relations RecipeLine and CampaignItem, so the ERD maps to the **31 relations** in Section 5.
 
### 4.1 Staff and Labour
 
**Requirements covered:** [Section 3.1]
 
**Entity sets**
 
| Entity set | Identifier | Represents |
|---|---|---|
| Restaurant | restaurant_id | A restaurant using the system |
| Role *(weak)* | restaurant_id + role_name | A job title defined by a restaurant, such as Server or Line Cook |
| Staff | staff_id | An employee of a restaurant |
| HourlyStaff *(isa Staff)* | staff_id (inherited) | A staff member paid by the hour |
| SalariedStaff *(isa Staff)* | staff_id (inherited) | A staff member paid a monthly salary |
| StaffCredential | username | The login details of a staff member who uses the app |
| Shift | shift_id | A scheduled block of work for one staff member |
| SwapRequest | swap_id | An offer to give away a shift, possibly covered by someone else |
| TimeClockEvent | event_id | One clock-in, clock-out, or break punch |
| TimeOffRequest | request_id | A staff member's request for days off |
| PayRecord | pay_record_id | The pay of one staff member for one pay period |
| StaffingRequirement | requirement_id | How many staff a department needs for a time slot on a date |
 
**Relationships**
 
| Relationship | Reads as | Multiplicity | (min, max) |
|---|---|---|---|
| Defines *(weak entity)* | A restaurant defines roles | many-one | Role (1,1) · Restaurant (0,n) |
| Holds | A staff member holds a role | many-one | Staff (1,1) · Role (0,n) |
| isa | A staff member is either hourly or salaried | isa | — |
| HasLogin | A staff member has a login | one-one | StaffCredential (1,1) · Staff (0,1) |
| Works | A shift is worked by a staff member | many-one | Shift (1,1) · Staff (0,n) |
| Offers | A swap request offers a shift | many-one | SwapRequest (1,1) · Shift (0,n) |
| Covers | A staff member covers a swap request | many-one | SwapRequest (0,1) · Staff (0,n) |
| DecidesSwap | A manager approves or denies a swap request | many-one | SwapRequest (0,1) · Staff (0,n) |
| Clocks | A staff member logs time clock events | many-one | TimeClockEvent (1,1) · Staff (0,n) |
| Punches | A time clock event is punched for a shift | many-one | TimeClockEvent (0,1) · Shift (0,n) |
| Requests | A staff member makes time-off requests | many-one | TimeOffRequest (1,1) · Staff (0,n) |
| DecidesTimeOff | A manager approves or rejects a time-off request | many-one | TimeOffRequest (0,1) · Staff (0,n) |
| PaidTo | A pay record is paid to a staff member | many-one | PayRecord (1,1) · Staff (0,n) |
| Needs | A restaurant needs staffing requirements | many-one | StaffingRequirement (1,1) · Restaurant (0,n) |
 
### 4.2 Menu and Inventory
 
**Requirements covered:** [Section 3.2]
 
**Entity sets**
 
| Entity set | Identifier | Represents |
|---|---|---|
| MenuCategory | category_id | A section of a restaurant's menu, such as Mains or Drinks |
| MenuItem | menu_item_id | A dish or drink that can be ordered |
| InventoryItem | inventory_item_id | An ingredient or supply the restaurant keeps in stock |
| StockMovement | movement_id | One logged change to the quantity of an inventory item |
 
**Relationships**
 
| Relationship | Reads as | Multiplicity | (min, max) |
|---|---|---|---|
| HasMenu | A restaurant has menu categories | many-one | MenuCategory (1,1) · Restaurant (0,n) |
| InCategory | A menu item is in a category | many-one | MenuItem (1,1) · MenuCategory (0,n) |
| HasInventory | A restaurant has inventory items | many-one | InventoryItem (1,1) · Restaurant (0,n) |
| Uses | A menu item uses inventory items (attribute: `qty_per_serving`) | many-many | MenuItem (0,n) · InventoryItem (0,n) |
| Moves | A stock movement changes an inventory item | many-one | StockMovement (1,1) · InventoryItem (0,n) |
 
### 4.3 Front of House
 
**Requirements covered:** [Section 3.3]
 
**Entity sets**
 
| Entity set | Identifier | Represents |
|---|---|---|
| DiningTable | table_id | A physical table in a restaurant |
| Customer | customer_id | A person who orders or reserves |
| Reservation | reservation_id | A booking of a table for a date, time, and name |
| CustomerOrder | order_id | An order placed at a restaurant |
| DineInOrder *(isa CustomerOrder)* | order_id (inherited) | An order eaten at a table |
| DeliveryOrder *(isa CustomerOrder)* | order_id (inherited) | An order delivered to an address, in-house or by Uber Eats |
| KitchenTicket | ticket_id | One batch of an order sent to the kitchen display |
| OrderItem *(weak)* | order_id + line_no | One line of an order |
| Review | review_id | A customer's rating of an order |
 
**Relationships**
 
| Relationship | Reads as | Multiplicity | (min, max) |
|---|---|---|---|
| HasTable | A restaurant has tables | many-one | DiningTable (1,1) · Restaurant (0,n) |
| BookedBy | A reservation is booked by a customer | many-one | Reservation (1,1) · Customer (0,n) |
| BookedAt | A reservation is booked at a table | many-one | Reservation (1,1) · DiningTable (0,n) |
| Receives | A restaurant receives orders | many-one | CustomerOrder (1,1) · Restaurant (0,n) |
| Orders | A customer places an order | many-one | CustomerOrder (0,1) · Customer (0,n) |
| isa | An order can be a dine-in order or a delivery order (pickup orders need no extra attributes) | isa | — |
| SeatedAt | A dine-in order is seated at a table (attribute: `party_size`) | many-one | DineInOrder (1,1) · DiningTable (0,n) |
| ServedBy | A dine-in order is served by a staff member | many-one | DineInOrder (0,1) · Staff (0,n) |
| Contains *(weak entity)* | An order contains order items | many-one | OrderItem (1,1) · CustomerOrder (1,n) |
| OfItem | An order item is of a menu item | many-one | OrderItem (1,1) · MenuItem (0,n) |
| ForOrder | A kitchen ticket is for an order | many-one | KitchenTicket (1,1) · CustomerOrder (0,n) |
| OnTicket | An order item is on a kitchen ticket | many-one | OrderItem (0,1) · KitchenTicket (1,n) |
| About | A review is about an order | one-one | Review (1,1) · CustomerOrder (0,1) |
 
### 4.4 Marketing and Analytics
 
**Requirements covered:** [Section 3.4]
 
**Entity sets**
 
| Entity set | Identifier | Represents |
|---|---|---|
| Campaign | campaign_id | A marketing campaign run by a restaurant |
| Announcement | announcement_id | A message posted to the staff dashboard |
| WeatherObservation *(weak)* | restaurant_id + observed_date | The weather at a restaurant on one day, used by the recommendation features |
| Insight | insight_id | A recommendation generated for the owner/manager |
 
**Relationships**
 
| Relationship | Reads as | Multiplicity | (min, max) |
|---|---|---|---|
| Runs | A restaurant runs campaigns | many-one | Campaign (1,1) · Restaurant (0,n) |
| Promotes | A campaign promotes menu items | many-many | Campaign (1,n) · MenuItem (0,n) |
| PostedBy | An announcement is posted by a staff member | many-one | Announcement (1,1) · Staff (0,n) |
| RecordedFor *(weak entity)* | A weather observation is recorded for a restaurant | many-one | WeatherObservation (1,1) · Restaurant (0,n) |
| Generates | Insights are generated for a restaurant | many-one | Insight (1,1) · Restaurant (0,n) |
 
**Design decisions**
 
- **Inheritance (isa).** Staff is split into HourlyStaff and SalariedStaff, and CustomerOrder into DineInOrder and DeliveryOrder. Each subclass only holds its own attributes, so the 6 attributes that had to be NULL for some rows are gone (G3). Pickup orders have no extra attributes, so they stay as plain CustomerOrder rows.
- **SeatedAt and ServedBy** belong to DineInOrder, because only dine-in orders have a table and a server.
- **Weak entity sets.** A role name (Server) is only unique inside one restaurant, an order line number is only unique inside one order, and there is one weather observation per restaurant per day. So Role, OrderItem, and WeatherObservation are identified through their owner.
- **Staff in two roles.** SwapRequest is connected to Staff twice (*Covers* and *DecidesSwap*), and TimeOffRequest is connected to Staff twice (*Requests* and *DecidesTimeOff*), so the foreign keys get different names: cover_staff_id, staff_id, and decided_by.
- **Derived values are not stored.** Stock levels, order totals, and gross pay are calculated from other data instead of being stored.
- **Kitchen tickets.** An order can be sent to the kitchen in more than one batch, so KitchenTicket is its own entity set and each order item points to the ticket it is on.
- **Analytics data.** WeatherObservation and Insight store the data the machine learning features in the backend already use, so the database now matches the backend.
- **No *Posts* relationship.** An announcement is connected to its restaurant through its author (*PostedBy* → Staff → Restaurant). A direct *Posts* relationship would store the same fact twice and was a 3NF violation, so it was removed.
- **Participation that keys cannot enforce.** Contains (an order has at least one item), OnTicket (a ticket has at least one item), and Promotes (a campaign promotes at least one menu item) have a minimum of 1. They are enforced by triggers T5–T6 (Sprint 2, S2-G6): the last item of an order, a kitchen ticket, or a campaign cannot be deleted. A new parent row can be empty for a moment before its children are inserted, so the rule check in `seed.sql` also checks the sample data.
### 4.5 Requirement ↔ ERD Checklist
 
Every data requirement in Section 3 is matched to the ERD, and every entity set and relationship is used by at least one requirement.
 
| Section | Data requirement | Entity sets | Relationships |
|---|---|---|---|
| 3.1 | Restaurants with id's | Restaurant | — |
| 3.1 | Roles of each restaurant, with their department | Role | Defines |
| 3.1 | Staff with id's, contact details, hire date, and active status | Staff | Holds |
| 3.1 | Hourly staff with their hourly rate; salaried staff with their monthly salary | HourlyStaff, SalariedStaff | isa |
| 3.1 | Login credentials for staff who use the app | StaffCredential | HasLogin |
| 3.1 | Shifts: who works, start and end time | Shift | Works |
| 3.1 | Swap requests: which shift, who covers, who decided, status | SwapRequest | Offers, Covers, DecidesSwap |
| 3.1 | Time clock events: who, which shift, event type, time | TimeClockEvent | Clocks, Punches |
| 3.1 | Time-off requests: who, dates, hours, reason, who decided, status | TimeOffRequest | Requests, DecidesTimeOff |
| 3.1 | Pay records: who, pay period, hours worked, rate at that time, bonus, deductions | PayRecord | PaidTo |
| 3.1 | Staffing requirements: date, time slot, department, number of staff needed | StaffingRequirement | Needs |
| 3.2 | Menu categories with display order | MenuCategory | HasMenu |
| 3.2 | Menu items with price and availability | MenuItem | InCategory |
| 3.2 | Inventory items with unit, par level, and lead time | InventoryItem | HasInventory |
| 3.2 | Recipes: quantity of each ingredient per dish | — | Uses (`qty_per_serving`) |
| 3.2 | Stock movements: type, amount, cost, reason, time | StockMovement | Moves |
| 3.3 | Dining tables with label, seats, and section | DiningTable | HasTable |
| 3.3 | Customers with id's and a unique phone number | Customer | — |
| 3.3 | Reservations: who, which table, when, party size | Reservation | BookedBy, BookedAt |
| 3.3 | Orders: restaurant, channel, status, payment, tip, timestamps | CustomerOrder | Receives, Orders |
| 3.3 | Dine-in details: table, server, party size | DineInOrder | isa, SeatedAt, ServedBy |
| 3.3 | Delivery details: address, notes, courier, external reference | DeliveryOrder | isa |
| 3.3 | Kitchen tickets: which order, batch number, status, priority, timestamps | KitchenTicket | ForOrder |
| 3.3 | Order lines: dish, quantity, price at time of sale, notes, which ticket | OrderItem | Contains, OfItem, OnTicket |
| 3.3 | Reviews: rating and comment, at most one per order | Review | About |
| 3.4 | Campaigns: restaurant, name, start and end date, budget | Campaign | Runs |
| 3.4 | Which menu items each campaign promotes | — | Promotes |
| 3.4 | Announcements: author (the restaurant comes from the author), message, type, active status, time | Announcement | PostedBy |
| 3.4 | Weather observations: restaurant, date, max and min temperature, condition, precipitation | WeatherObservation | RecordedFor |
| 3.4 | Insights: restaurant, title, message, type, created and expiry time | Insight | Generates |
 
**Result:** 30/30 data requirements matched; 29/29 entity sets and 35/35 relationships used by at least one requirement.
 
---

### 4.6 Inheritance: Three Styles Compared (S2-G7)

**Staff → HourlyStaff, SalariedStaff**

A = staff_id, B = restaurant_id, C = role_name, D = name, E = email, F = phone, G = hire_date, H = is_active, I = hourly_rate, J = monthly_salary

| Style | Relations | NULLs | Foreign keys to Staff (10 in the schema) | "List all staff with their pay" |
|---|---|---|---|---|
| **E/R** (chosen) | Staff(A, B, C, D, E, F, G, H), HourlyStaff(A, I), SalariedStaff(A, J) | 0 | All 10 point to one table, Staff | 2 LEFT JOINs |
| **Object-oriented** | HourlyStaff(A, B, C, D, E, F, G, H, I), SalariedStaff(A, B, C, D, E, F, G, H, J) | 0 | Cannot be declared: a foreign key can only point to one table, but a staff member is in one of two | UNION of 2 tables |
| **NULLs** | Staff(A, B, C, D, E, F, G, H, I, J) | 1 per row (I or J; 9 in `seed.sql`) | All 10 point to Staff | No join |

**CustomerOrder → DineInOrder, DeliveryOrder**

A = order_id, B = restaurant_id, C = customer_id, D = channel, E = status, F = payment_type, G = tip, H = created_at, I = started_at, J = finished_at, K = table_id, L = server_id, M = party_size, N = delivery_address, O = delivery_notes, P = courier, Q = external_order_ref

| Style | Relations | NULLs | Foreign keys to CustomerOrder (OrderItem, KitchenTicket, Review) | "List all orders of a restaurant" |
|---|---|---|---|---|
| **E/R** (chosen) | CustomerOrder(A, B, C, D, E, F, G, H, I, J), DineInOrder(A, K, L, M), DeliveryOrder(A, N, O, P, Q) | 0 | All 3 point to one table | One table |
| **Object-oriented** | PickupOrder(A, B, C, D, E, F, G, H, I, J), DineInOrder(A, B, C, D, E, F, G, H, I, J, K, L, M), DeliveryOrder(A, B, C, D, E, F, G, H, I, J, N, O, P, Q) | 0 | Cannot be declared (an order is in one of three tables) | UNION of 3 tables |
| **NULLs** | CustomerOrder(A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Q) | 4 per dine-in (N–Q), 3 per delivery (K–M), 7 per pickup (K–Q) | All 3 point to CustomerOrder | One table |

**Decision: E/R style for both.**
- The object-oriented style breaks 13 foreign keys (10 to Staff, 3 to CustomerOrder), so `schema.sql` could no longer stop, for example, a shift for a staff member that does not exist.
- The NULL style is easier to query, but it brings back the NULL attributes removed in Sprint 1 (G3). It would also need extra CHECKs, for example "exactly one of I (hourly_rate) and J (monthly_salary) is NOT NULL".
- The E/R style keeps every foreign key and has no NULLs. Its cost is one join when the subclass attributes are needed (Q6, Q13).
  
### 4.7 ERD Quality: Batini Criteria (S2-G7)
 
The ERD is rated on the 8 design criteria from the Improving Conceptual Designs lecture.
 
| Criterion | What it asks | Rating | Evidence |
|---|---|---|---|
| Completeness | Every requirement is in the ERD | Met | Every requirement in Section 3 maps to an entity set or relationship (Section 4.5). All 51 query requirements in Section 8 are written and tested on the schema |
| Correctness | The ER concepts are used correctly: no attribute that should be an entity set, no missing inheritance, no relationship with the wrong number of entity sets, no missing identifier or min/max | Met | Every entity set has an identifier. Inheritance is used for both staff types and order types. Every relationship connects the right entity sets and has a (min, max) (Sections 4.1–4.4). Customer, Role and KitchenTicket are entity sets, not attributes, because they have their own attributes and relationships. `schema.sql` built from the ERD loads, and 54/54 bad statements are rejected (S2-G6) |
| Minimality | Every fact is stored once | Partly met | *Posts* and the `fulfillment` attribute were removed because they repeated other facts (N3), and derived values are not stored. One overlap is left: a dine-in order reaches its restaurant two ways (*Receives*, and *SeatedAt* → DiningTable → *HasTable*). It is kept so that every order has a restaurant, and triggers T3–T4 make sure both paths agree |
| Expressiveness | Requirements are shown naturally | Met | isa for the two kinds of staff and orders, weak entity sets for Role, OrderItem and WeatherObservation, and relationship attributes (`qty_per_serving`, `party_size`) |
| Readability | Drawn on a grid, few line crossings and bends, parents above children | Partly met | The same naming style everywhere, and the tables in 4.1–4.4 split the ERD by module. The full figure has 29 entity sets and many long lines that cross, and the subclasses are not always drawn below their parents |
| Self-explanation | The diagram explains itself without extra text | Partly met | Keys, weak entities, isa and arrowheads are in the figure. The (min, max) values and the CHECK rules (S2-G6) are only in tables and `schema.sql`, not in the figure |
| Extensibility | Easy to change for new requirements | Met | Every module hangs off Restaurant, so a new restaurant needs only new rows. A new kind of order or staff is a new subclass. A new courier or channel needs an ENUM change |
| Normality | The relations fit BCNF, 3NF or 4NF | Met | 29/31 relations in BCNF and 2 in 3NF on purpose (N1, N2), no 4NF violations (Sections 7.3–7.6) |
 
---
 
 
## 5. Relational Schema
 
The ERD in Section 4 maps to **31 relations**. 
 
| ERD construct | Mapping | Example |
|---|---|---|
| Entity set | One relation; its identifier becomes the primary key | Customer |
| Many-one relationship | Foreign key on the "many" side | *Works* → Shift.staff_id |
| Many-many relationship | Mapping relation whose key combines both identifiers | *Uses* → RecipeLine, *Promotes* → CampaignItem |
| One-one relationship | The key of one side is also the foreign key | *HasLogin* → StaffCredential.staff_id |
| Weak entity set | Owner's key + partial key form the primary key | Role(restaurant_id, role_name) |
| Inheritance (isa), E/R style | One relation per subclass, holding the superclass key and only the subclass's own attributes | HourlyStaff(staff_id, hourly_rate) |
| Role labels | Become the foreign key's column name | *Covers* (cover) → cover_staff_id |
 
### Staff and Labour
 
- Restaurant(<ins>restaurant_id</ins>: INT, name: VARCHAR(100), address: VARCHAR(255), phone: VARCHAR(20), currency: CHAR(3))
- Role(<ins>restaurant_id</ins>: INT → Restaurant, <ins>role_name</ins>: VARCHAR(50), department: ENUM('FRONT_OF_HOUSE', 'KITCHEN', 'MANAGEMENT'))
- Staff(<ins>staff_id</ins>: INT, (restaurant_id: INT, role_name: VARCHAR(50)) → Role, name: VARCHAR(100), email: VARCHAR(255), phone: VARCHAR(20), hire_date: DATE, is_active: BOOLEAN)
- HourlyStaff(<ins>staff_id</ins>: INT → Staff, hourly_rate: DECIMAL(10,2))
- SalariedStaff(<ins>staff_id</ins>: INT → Staff, monthly_salary: DECIMAL(10,2))
- StaffCredential(<ins>staff_id</ins>: INT → Staff, username: VARCHAR(50), password_hash: CHAR(60), force_reset: BOOLEAN, last_login_at: DATETIME)
- Shift(<ins>shift_id</ins>: INT, staff_id: INT → Staff, start_at: DATETIME, end_at: DATETIME, notes: VARCHAR(255))
- SwapRequest(<ins>swap_id</ins>: INT, shift_id: INT → Shift, cover_staff_id: INT → Staff, decided_by: INT → Staff, status: ENUM('PENDING', 'APPROVED', 'DENIED'), created_at: DATETIME)
- TimeClockEvent(<ins>event_id</ins>: INT, staff_id: INT → Staff, shift_id: INT → Shift, event_type: ENUM('CLOCK_IN', 'CLOCK_OUT', 'BREAK_START', 'BREAK_END'), occurred_at: DATETIME, note: VARCHAR(255))
- TimeOffRequest(<ins>request_id</ins>: INT, staff_id: INT → Staff, decided_by: INT → Staff, start_date: DATE, end_date: DATE, hours: DECIMAL(10,2), reason: VARCHAR(255), status: ENUM('PENDING', 'APPROVED', 'REJECTED'), created_at: DATETIME)
- PayRecord(<ins>pay_record_id</ins>: INT, staff_id: INT → Staff, period_start: DATE, period_end: DATE, hours_worked: DECIMAL(10,2), rate_snapshot: DECIMAL(10,2), bonus: DECIMAL(10,2), deductions: DECIMAL(10,2))
- StaffingRequirement(<ins>requirement_id</ins>: INT, restaurant_id: INT → Restaurant, work_date: DATE, start_time: TIME, end_time: TIME, department: ENUM('FRONT_OF_HOUSE', 'KITCHEN', 'MANAGEMENT'), required_count: INT)
### Menu and Inventory
 
- MenuCategory(<ins>category_id</ins>: INT, restaurant_id: INT → Restaurant, name: VARCHAR(50), sort_order: INT)
- MenuItem(<ins>menu_item_id</ins>: INT, category_id: INT → MenuCategory, name: VARCHAR(100), price: DECIMAL(10,2), is_available: BOOLEAN)
- InventoryItem(<ins>inventory_item_id</ins>: INT, restaurant_id: INT → Restaurant, name: VARCHAR(100), unit: ENUM('g', 'kg', 'ml', 'l', 'unit'), par_level: DECIMAL(10,2), lead_time_days: INT)
- RecipeLine(<ins>menu_item_id</ins>: INT → MenuItem, <ins>inventory_item_id</ins>: INT → InventoryItem, qty_per_serving: DECIMAL(10,2))
- StockMovement(<ins>movement_id</ins>: INT, inventory_item_id: INT → InventoryItem, movement_type: ENUM('RECEIVE', 'CONSUME', 'WASTE', 'ADJUST'), quantity_delta: DECIMAL(10,2), unit_cost: DECIMAL(10,2), reason: VARCHAR(255), occurred_at: DATETIME)
### Front of House
 
- DiningTable(<ins>table_id</ins>: INT, restaurant_id: INT → Restaurant, label: VARCHAR(10), seats: INT, section: VARCHAR(30))
- Customer(<ins>customer_id</ins>: INT, name: VARCHAR(100), phone: VARCHAR(20), email: VARCHAR(255))
- Reservation(<ins>reservation_id</ins>: INT, table_id: INT → DiningTable, customer_id: INT → Customer, reserved_for: DATETIME, party_size: INT, status: ENUM('BOOKED', 'SEATED', 'CANCELLED', 'NO_SHOW'))
- CustomerOrder(<ins>order_id</ins>: INT, restaurant_id: INT → Restaurant, customer_id: INT → Customer, channel: ENUM('IN_PERSON', 'PHONE', 'ONLINE'), status: ENUM('PENDING', 'CONFIRMED', 'FULFILLED', 'CANCELLED'), payment_type: ENUM('CASH', 'CARD', 'ONLINE', 'THIRD_PARTY'), tip: DECIMAL(10,2), created_at: DATETIME, started_at: DATETIME, finished_at: DATETIME)
- DineInOrder(<ins>order_id</ins>: INT → CustomerOrder, table_id: INT → DiningTable, server_id: INT → Staff, party_size: INT)
- DeliveryOrder(<ins>order_id</ins>: INT → CustomerOrder, delivery_address: VARCHAR(255), delivery_notes: VARCHAR(255), courier: ENUM('IN_HOUSE', 'UBER_EATS'), external_order_ref: VARCHAR(64))
- KitchenTicket(<ins>ticket_id</ins>: INT, order_id: INT → CustomerOrder, batch_no: INT, status: ENUM('NEW', 'COOKING', 'READY'), is_priority: BOOLEAN, created_at: DATETIME, completed_at: DATETIME)
- OrderItem(<ins>order_id</ins>: INT → CustomerOrder, <ins>line_no</ins>: INT, menu_item_id: INT → MenuItem, ticket_id: INT → KitchenTicket, quantity: INT, unit_price: DECIMAL(10,2), notes: VARCHAR(255))
- Review(<ins>review_id</ins>: INT, order_id: INT → CustomerOrder, rating: INT, comment: TEXT, created_at: DATETIME)
### Marketing and Analytics
 
- Campaign(<ins>campaign_id</ins>: INT, restaurant_id: INT → Restaurant, name: VARCHAR(100), start_date: DATE, end_date: DATE, budget: DECIMAL(10,2))
- CampaignItem(<ins>campaign_id</ins>: INT → Campaign, <ins>menu_item_id</ins>: INT → MenuItem)
- Announcement(<ins>announcement_id</ins>: INT, author_id: INT → Staff, message: TEXT, announcement_type: ENUM('INFO', 'WARNING', 'PROMO'), is_active: BOOLEAN, created_at: DATETIME)
- WeatherObservation(<ins>restaurant_id</ins>: INT → Restaurant, <ins>observed_date</ins>: DATE, temp_max: DECIMAL(10,2), temp_min: DECIMAL(10,2), condition: ENUM('SUNNY', 'CLOUDY', 'RAIN', 'SNOW'), precipitation_mm: DECIMAL(10,2))
- Insight(<ins>insight_id</ins>: INT, restaurant_id: INT → Restaurant, title: VARCHAR(100), message: TEXT, insight_type: ENUM('INFO', 'ALERT', 'SUCCESS'), created_at: DATETIME, expires_at: DATETIME)
---
 
## 6. Keys
 
**Definitions**
 
- **Superkey:** any set of attributes whose closure is the whole relation.
- **Candidate key:** a column, or a minimal set of columns, that can uniquely identify any row in a database table.
- **Primary key:** a constraint that uniquely identifies each record in a database table
- **Non-prime attribute:** an attribute that is not part of any candidate key.
### Staff and Labour
 
| Relation | Candidate keys | Primary key | Superkeys | Non-prime attributes |
|---|---|---|---|---|
| Restaurant | {restaurant_id} | restaurant_id | any set containing restaurant_id | name, address, phone, currency |
| Role | {restaurant_id, role_name} | (restaurant_id, role_name) | any set containing both restaurant_id and role_name | department |
| Staff | {staff_id} | staff_id | any set containing staff_id | restaurant_id, role_name, name, email, phone, hire_date, is_active |
| HourlyStaff | {staff_id} | staff_id | any set containing staff_id | hourly_rate |
| SalariedStaff | {staff_id} | staff_id | any set containing staff_id | monthly_salary |
| StaffCredential | {staff_id}, {username} | staff_id | any set containing staff_id *or* username | password_hash, force_reset, last_login_at |
| Shift | {shift_id} | shift_id | any set containing shift_id | staff_id, start_at, end_at, notes |
| SwapRequest | {swap_id} | swap_id | any set containing swap_id | shift_id, cover_staff_id, decided_by, status, created_at |
| TimeClockEvent | {event_id}, {staff_id, occurred_at} | event_id | any set containing event_id, *or* containing both staff_id and occurred_at | shift_id, event_type, note |
| TimeOffRequest | {request_id} | request_id | any set containing request_id | staff_id, decided_by, start_date, end_date, hours, reason, status, created_at |
| PayRecord | {pay_record_id}, {staff_id, period_start} | pay_record_id | any set containing pay_record_id, *or* containing both staff_id and period_start | period_end, hours_worked, rate_snapshot, bonus, deductions |
| StaffingRequirement | {requirement_id}, {restaurant_id, work_date, department, start_time} | requirement_id | any set containing requirement_id, *or* containing all of restaurant_id, work_date, department, and start_time | end_time, required_count |
 
 
### Menu and Inventory
 
| Relation | Candidate keys | Primary key | Superkeys | Non-prime attributes |
|---|---|---|---|---|
| MenuCategory | {category_id}, {restaurant_id, name} | category_id | any set containing category_id, *or* containing both restaurant_id and name | sort_order |
| MenuItem | {menu_item_id}, {category_id, name} | menu_item_id | any set containing menu_item_id, *or* containing both category_id and name | price, is_available |
| InventoryItem | {inventory_item_id}, {restaurant_id, name} | inventory_item_id | any set containing inventory_item_id, *or* containing both restaurant_id and name | unit, par_level, lead_time_days |
| RecipeLine (from the "Uses" relationship) | {menu_item_id, inventory_item_id} | (menu_item_id, inventory_item_id) | the key itself, or the key plus qty_per_serving | qty_per_serving |
| StockMovement | {movement_id} | movement_id | any set containing movement_id | inventory_item_id, movement_type, quantity_delta, unit_cost, reason, occurred_at |
 
### Front of House
 
| Relation | Candidate keys | Primary key | Superkeys | Non-prime attributes |
|---|---|---|---|---|
| DiningTable | {table_id}, {restaurant_id, label} | table_id | any set containing table_id, *or* containing both restaurant_id and label | seats, section |
| Customer | {customer_id}, {phone} | customer_id | any set containing customer_id *or* phone | name, email |
| Reservation | {reservation_id}, {table_id, reserved_for} | reservation_id | any set containing reservation_id, *or* containing both table_id and reserved_for | customer_id, party_size, status |
| CustomerOrder | {order_id} | order_id | any set containing order_id | restaurant_id, customer_id, channel, status, payment_type, tip, created_at, started_at, finished_at |
| DineInOrder | {order_id} | order_id | any set containing order_id | table_id, server_id, party_size |
| DeliveryOrder | {order_id} | order_id | any set containing order_id | delivery_address, delivery_notes, courier, external_order_ref |
| KitchenTicket | {ticket_id}, {order_id, batch_no} | ticket_id | any set containing ticket_id, *or* containing both order_id and batch_no | status, is_priority, created_at, completed_at |
| OrderItem | {order_id, line_no} | (order_id, line_no) | any set containing both order_id and line_no | menu_item_id, ticket_id, quantity, unit_price, notes |
| Review | {review_id}, {order_id} | review_id | any set containing review_id *or* order_id | rating, comment, created_at |
 
### Marketing and Analytics
 
| Relation | Candidate keys | Primary key | Superkeys | Non-prime attributes |
|---|---|---|---|---|
| Campaign | {campaign_id} | campaign_id | any set containing campaign_id | restaurant_id, name, start_date, end_date, budget |
| CampaignItem (from the "Promotes" relationship) | {campaign_id, menu_item_id} | (campaign_id, menu_item_id) | the key itself | none |
| Announcement | {announcement_id} | announcement_id | any set containing announcement_id | author_id, message, announcement_type, is_active, created_at |
| WeatherObservation | {restaurant_id, observed_date} | (restaurant_id, observed_date) | any set containing both restaurant_id and observed_date | temp_max, temp_min, condition, precipitation_mm |
| Insight | {insight_id} | insight_id | any set containing insight_id | restaurant_id, title, message, insight_type, created_at, expires_at |
---
 
## 7. Functional Dependencies and BCNF
 
### 7.1 Functional Dependencies
 
The non-trivial functional dependencies of each relation, in the notation X → Y. When several attributes appear on the left side, they determine the right side *together*.
 
**Staff and Labour**
 
| Relation | Functional dependencies |
|---|---|
| Restaurant | restaurant_id → name, address, phone, currency |
| Role | restaurant_id, role_name → department |
| Staff | staff_id → restaurant_id, role_name, name, email, phone, hire_date, is_active |
| HourlyStaff | staff_id → hourly_rate |
| SalariedStaff | staff_id → monthly_salary |
| StaffCredential | staff_id → username, password_hash, force_reset, last_login_at<br>username → staff_id, password_hash, force_reset, last_login_at |
| Shift | shift_id → staff_id, start_at, end_at, notes |
| SwapRequest | swap_id → shift_id, cover_staff_id, decided_by, status, created_at |
| TimeClockEvent | event_id → staff_id, shift_id, event_type, occurred_at, note |
| TimeOffRequest | request_id → staff_id, decided_by, start_date, end_date, hours, reason, status, created_at |
| PayRecord | pay_record_id → staff_id, period_start, period_end, hours_worked, rate_snapshot, bonus, deductions<br>staff_id, period_start → pay_record_id, period_end, hours_worked, rate_snapshot, bonus, deductions |
| StaffingRequirement | requirement_id → restaurant_id, work_date, start_time, end_time, department, required_count<br>restaurant_id, work_date, department, start_time → requirement_id, end_time, required_count |
 
**Menu and Inventory**
 
| Relation | Functional dependencies |
|---|---|
| MenuCategory | category_id → restaurant_id, name, sort_order<br>restaurant_id, name → category_id, sort_order |
| MenuItem | menu_item_id → category_id, name, price, is_available<br>category_id, name → menu_item_id, price, is_available |
| InventoryItem | inventory_item_id → restaurant_id, name, unit, par_level, lead_time_days<br>restaurant_id, name → inventory_item_id, unit, par_level, lead_time_days |
| RecipeLine (from the "Uses" relationship) | menu_item_id, inventory_item_id → qty_per_serving |
| StockMovement | movement_id → inventory_item_id, movement_type, quantity_delta, unit_cost, reason, occurred_at |
 
**Front of House**
 
| Relation | Functional dependencies |
|---|---|
| DiningTable | table_id → restaurant_id, label, seats, section<br>restaurant_id, label → table_id, seats, section |
| Customer | customer_id → name, phone, email<br>phone → customer_id, name, email |
| Reservation | reservation_id → table_id, customer_id, reserved_for, party_size, status<br>table_id, reserved_for → reservation_id, customer_id, party_size, status |
| CustomerOrder | order_id → restaurant_id, customer_id, channel, status, payment_type, tip, created_at, started_at, finished_at |
| DineInOrder | order_id → table_id, server_id, party_size |
| DeliveryOrder | order_id → delivery_address, delivery_notes, courier, external_order_ref |
| KitchenTicket | ticket_id → order_id, batch_no, status, is_priority, created_at, completed_at<br>order_id, batch_no → ticket_id, status, is_priority, created_at, completed_at |
| OrderItem | order_id, line_no → menu_item_id, ticket_id, quantity, unit_price, notes |
| Review | review_id → order_id, rating, comment, created_at<br>order_id → review_id, rating, comment, created_at |
 
**Marketing and Analytics**
 
| Relation | Functional dependencies |
|---|---|
| Campaign | campaign_id → restaurant_id, name, start_date, end_date, budget |
| CampaignItem (from the "Promotes" relationship) | none (only the trivial FD campaign_id, menu_item_id → campaign_id, menu_item_id) |
| Announcement | announcement_id → author_id, message, announcement_type, is_active, created_at |
| WeatherObservation | restaurant_id, observed_date → temp_max, temp_min, condition, precipitation_mm |
| Insight | insight_id → restaurant_id, title, message, insight_type, created_at, expires_at |
 
 
### 7.2 BCNF Decompositions
 
**Example of the method.** With A → B, B → C, and AB → D:
- {A}⁺: start with A; A → B adds B; B → C adds C; now A and B are both in, so AB → D adds D. {A}⁺ = {A, B, C, D}, so A is a key.
- {B}⁺: start with B; B → C adds C. {B}⁺ = {B, C}, not all attributes, so B → C is a BCNF violation.
#### Staff and Labour
 
##### D1: Staff → Role + Staff
 
| Letter | A | B | C | D | E |
|---|---|---|---|---|---|
| Attribute | staff_id | restaurant_id | role_name | department | name |
 
- **FDs:** A → B, C, D, E and B, C → D (a role is always in the same department)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E}, so A is a key
  - {B, C}⁺ = {B, C, D}, not all attributes, so **B, C → D is a BCNF violation**
- **Decomposition on B, C → D:**
  - R1 = {B, C, D}
  - R2 = {A, B, C, E}
- **After:** **Role**(restaurant_id, role_name, department) and **Staff**(staff_id, restaurant_id, role_name, name, …)
##### D2: SwapRequest
 
| Letter | A | B | C | D | E |
|---|---|---|---|---|---|
| Attribute | swap_id | shift_id | requester_id | status | created_at |
 
- **FDs:** A → B, C, D, E and B → C (only the owner of a shift can offer it)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E}, so A is a key
  - {B}⁺ = {B, C}, not all attributes, so **B → C is a BCNF violation**
- **Decomposition on B → C:**
  - R1 = {B}⁺ = {B, C}
  - R2 = {A, B, D, E}
- **After:** **SwapRequest**(swap_id, shift_id, cover_staff_id, decided_by, status, created_at).
##### D3: TimeOffRequest
 
| Letter | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Attribute | request_id | staff_id | staff_name | restaurant_id | start_date | status |
 
- **FDs:** A → B, C, D, E, F and B → C, D (a staff member always has the same name and restaurant)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E, F}, so A is a key
  - {B}⁺ = {B, C, D}, not all attributes, so **B → C, D is a BCNF violation**
- **Decomposition on B → C, D:**
  - R1 = {B}⁺ = {B, C, D}, which is already in Staff
  - R2 = {A, B, E, F}
- **After:** **TimeOffRequest**(request_id, staff_id, decided_by, start_date, end_date, hours, reason, status, created_at). 
##### D4: PayRecord
 
| Letter | A | B | C | D | E | F | G | H |
|---|---|---|---|---|---|---|---|---|
| Attribute | pay_record_id | staff_id | hours_worked | rate | gross_pay | bonus | deductions | total_pay |
 
- **FDs:** A → B, C, D, E, F, G, H and C, D → E (gross pay = hours × rate) and E, F, G → H (total pay = gross + bonus − deductions)
- **Closures:**
  - {A}⁺ = all attributes, so A is a key
  - {C, D}⁺ = {C, D, E}, not all attributes, so **C, D → E is a BCNF violation**
  - {E, F, G}⁺ = {E, F, G, H}, not all attributes, so **E, F, G → H is a BCNF violation**
- **Decomposition:** R1 = {C, D, E}
- **After:** **PayRecord**(pay_record_id, staff_id, period_start, period_end, hours_worked, rate_snapshot, bonus, deductions).
#### Menu and Inventory
 
##### D5: MenuItemIngredient → RecipeLine
 
| Letter | A | B | C | D |
|---|---|---|---|---|
| Attribute | menu_item_id | inventory_item_id | qty_per_serving | unit |
 
- **FDs:** A, B → C and B → D (an ingredient always has the same unit)
- **Closures:**
  - {A}⁺ = {A}
  - {B}⁺ = {B, D}, not all attributes, so **B → D is a BCNF violation**
  - {A, B}⁺ = {A, B, C, D}, so {A, B} is a key
- **Decomposition on B → D:**
  - R1 = {B}⁺ = {B, D}, which moves into InventoryItem
  - R2 = {A, B, C}
- **After:** **RecipeLine**(menu_item_id, inventory_item_id, qty_per_serving).
##### D6: Purchase → StockMovement
 
| Letter | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Attribute | purchase_id | inventory_item_id | restaurant_id | quantity | unit_cost | date |
 
- **FDs:** A → B, C, D, E, F and B → C (an ingredient belongs to one restaurant)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E, F}, so A is a key
  - {B}⁺ = {B, C}, not all attributes, so **B → C is a BCNF violation**
- **Decomposition on B → C:**
  - R1 = {B}⁺ = {B, C}, which is already in InventoryItem
  - R2 = {A, B, D, E, F}
- **After:** **StockMovement**.
#### Front of House
 
##### D7: Order → CustomerOrder + DineInOrder + Customer
 
| Letter | A | B | C | D | E | F | G |
|---|---|---|---|---|---|---|---|
| Attribute | order_id | table_id | table_label | table_section | restaurant_id | customer_phone | customer_name |
 
- **FDs:** A → B, C, D, E, F, G and B → C, D, E and F → G
- **Closures:**
  - {A}⁺ = {A, B, C, D, E, F, G}, so A is a key
  - {B}⁺ = {B, C, D, E}, not all attributes, so **B → C, D, E is a BCNF violation**
  - {F}⁺ = {F, G}, not all attributes, so **F → G is a BCNF violation**
- **Decomposition on F → G:**
  - R1 = {F}⁺ = {F, G}, which becomes Customer
  - R2 = {A, B, C, D, E, F}
- **After:** **CustomerOrder**(order_id, restaurant_id, customer_id, …), **DineInOrder**(order_id, table_id, server_id, party_size), and **Customer**(customer_id, name, phone, email).
##### D8: KitchenTicket
 
| Letter | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Attribute | ticket_id | order_id | table_label | server_name | restaurant_id | status |
 
- **FDs:** A → B, C, D, E, F and B → C, D, E (an order always has the same table, server, and restaurant)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E, F}, so A is a key
  - {B}⁺ = {B, C, D, E}, not all attributes, so **B → C, D, E is a BCNF violation**
- **Decomposition on B → C, D, E:**
  - R1 = {B}⁺ = {B, C, D, E}, which is already in CustomerOrder and DineInOrder
  - R2 = {A, B, F}
- **After:** **KitchenTicket**(ticket_id, order_id, batch_no, status, is_priority, created_at, completed_at).
---
 
### 7.3 BCNF Verification
 
**Staff and Labour**
 
| Relation | Closures of FD left sides | BCNF |
|---|---|---|
| Restaurant | {restaurant_id}⁺ = all attributes | ✓ |
| Role | {restaurant_id, role_name}⁺ = all attributes | ✓ |
| Staff | {staff_id}⁺ = all attributes | ✓ |
| HourlyStaff | {staff_id}⁺ = all attributes | ✓ |
| SalariedStaff | {staff_id}⁺ = all attributes | ✓ |
| StaffCredential | {staff_id}⁺ = all attributes<br>{username}⁺ = all attributes | ✓ |
| Shift | {shift_id}⁺ = all attributes | ✓ |
| SwapRequest | {swap_id}⁺ = all attributes | ✓ |
| TimeClockEvent | {event_id}⁺ = all attributes<br>{staff_id, occurred_at}⁺ = all attributes<br>{shift_id}⁺ = {shift_id, staff_id} | 3NF |
| TimeOffRequest | {request_id}⁺ = all attributes | ✓ |
| PayRecord | {pay_record_id}⁺ = all attributes<br>{staff_id, period_start}⁺ = all attributes | ✓ |
| StaffingRequirement | {requirement_id}⁺ = all attributes<br>{restaurant_id, work_date, department, start_time}⁺ = all attributes | ✓ |
 
 
**Menu and Inventory**
 
| Relation | Closures of FD left sides | BCNF |
|---|---|---|
| MenuCategory | {category_id}⁺ = all attributes<br>{restaurant_id, name}⁺ = all attributes | ✓ |
| MenuItem | {menu_item_id}⁺ = all attributes<br>{category_id, name}⁺ = all attributes | ✓ |
| InventoryItem | {inventory_item_id}⁺ = all attributes<br>{restaurant_id, name}⁺ = all attributes | ✓ |
| RecipeLine | {menu_item_id, inventory_item_id}⁺ = all attributes | ✓ |
| StockMovement | {movement_id}⁺ = all attributes | ✓ |
 
**Front of House**
 
| Relation | Closures of FD left sides | BCNF |
|---|---|---|
| DiningTable | {table_id}⁺ = all attributes<br>{restaurant_id, label}⁺ = all attributes | ✓ |
| Customer | {customer_id}⁺ = all attributes<br>{phone}⁺ = all attributes | ✓ |
| Reservation | {reservation_id}⁺ = all attributes<br>{table_id, reserved_for}⁺ = all attributes | ✓ |
| CustomerOrder | {order_id}⁺ = all attributes | ✓ |
| DineInOrder | {order_id}⁺ = all attributes | ✓ |
| DeliveryOrder | {order_id}⁺ = all attributes | ✓ |
| KitchenTicket | {ticket_id}⁺ = all attributes<br>{order_id, batch_no}⁺ = all attributes | ✓ |
| OrderItem | {order_id, line_no}⁺ = all attributes<br>{ticket_id}⁺ = {ticket_id, order_id} (hidden FD from the ERD) | 3NF  |
| Review | {review_id}⁺ = all attributes<br>{order_id}⁺ = all attributes | ✓ |
 
**Marketing and Analytics**
 
| Relation | Closures of FD left sides | BCNF |
|---|---|---|
| Campaign | {campaign_id}⁺ = all attributes | ✓ |
| CampaignItem | no non-trivial FDs (all attributes form the key) | ✓ |
| Announcement | {announcement_id}⁺ = all attributes | ✓ |
| WeatherObservation | {restaurant_id, observed_date}⁺ = all attributes | ✓ |
| Insight | {insight_id}⁺ = all attributes | ✓ |
 
### 7.5 Third Normal Form and Dependency Preservation
 
**Definitions**
 
- **Prime attribute:** an attribute that is part of some candidate key (a key, not just a superkey).
- **3NF:** an FD X → Y is in 3NF if X is a superkey, *or* every attribute in Y is prime. A relation is in 3NF if all of its FDs are in 3NF.
- **Dependency preserving:** after a decomposition, every original FD can still be checked inside one relation, without a join.
Every relation in BCNF is also in 3NF. All decompositions D1–D8 are dependency preserving: in each one, the violating FD goes into R1, where its left side becomes the key, and the original key stays in R2 with everything it determines. So no FD was lost.
 
**FDs read from the ERD.** Every many-one relationship from E to F gives the FD E's identifier → F's identifier. When a relation holds both E's identifier and F's identifier but is not E itself, this FD can be a hidden BCNF violation. Checking every relation this way found three FDs that are not in 7.1:
 
| Relation | Hidden FD | Comes from | Result |
|---|---|---|---|
| OrderItem | ticket_id → order_id | *ForOrder* | In 3NF (N1) |
| TimeClockEvent | shift_id → staff_id | *Works* | In 3NF (N2) |
| Announcement | author_id → restaurant_id | Staff → Restaurant | Not in 3NF, fixed |
 
#### N1: OrderItem (kept in 3NF)
 
| Letter | A | B | C | D | E | F | G |
|---|---|---|---|---|---|---|---|
| Attribute | order_id | line_no | menu_item_id | ticket_id | quantity | unit_price | notes |
 
- **FDs:** A, B → C, D, E, F, G and D → A (a kitchen ticket belongs to one order)
- **Closures:**
  - {A, B}⁺ = {A, B, C, D, E, F, G}, so {A, B} is a key
  - {D}⁺ = {D, A}, not all attributes, so **D → A is a BCNF violation**
- **3NF check:** A (order_id) is part of the key {A, B}, so A is prime. So **D → A is in 3NF**.
- **What BCNF decomposition would do:**
  - R1 = {D}⁺ = {D, A}
  - R2 = {B, C, D, E, F, G}
  - The FD A, B → C, D, E, F, G is lost, because A and B are no longer in the same relation. The rule "a line number is unique inside an order" could then only be checked with a join.
- **Decision:** keep OrderItem in 3NF. The redundancy is small (order_id is repeated once per line, and it is already part of the key), and the key stays enforceable with a PRIMARY KEY.
#### N2: TimeClockEvent (kept in 3NF)
 
| Letter | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Attribute | event_id | staff_id | shift_id | event_type | occurred_at | note |
 
- **FDs:** A → B, C, D, E, F and C → B (a shift is worked by one staff member) and B, E → A (a staff member cannot punch twice at the same moment)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E, F}, so A is a key
  - {B, E}⁺ = {B, E, A, C, D, F}, so {B, E} is also a key
  - {C}⁺ = {C, B}, not all attributes, so **C → B is a BCNF violation**
- **3NF check:** B (staff_id) is part of the key {B, E}, so B is prime. So **C → B is in 3NF**.
- **What BCNF decomposition would do:**
  - R1 = {C}⁺ = {C, B}, which is already in Shift
  - R2 = {A, C, D, E, F}
  - The FD B, E → A is lost, and so is staff_id. A staff member who clocks in without a scheduled shift (shift_id is empty) could not be recorded at all.
- **Decision:** keep TimeClockEvent in 3NF, because unscheduled clock-ins are a real case in the restaurant.
#### N3: Announcement (3NF synthesis, fixed)
 
| Letter | A | B | C | D | E | F | G |
|---|---|---|---|---|---|---|---|
| Attribute | announcement_id | restaurant_id | author_id | message | announcement_type | is_active | created_at |
 
- **FDs:** A → B, C, D, E, F, G and C → B (a staff member works at one restaurant)
- **Closures:**
  - {A}⁺ = {A, B, C, D, E, F, G}, so A is the only key
  - {C}⁺ = {C, B}, not all attributes, so **C → B is a BCNF violation**
- **3NF check:** B (restaurant_id) is not part of any key, so B is not prime. So **C → B is a 3NF violation too**.
- **3NF synthesis:**
  1. **Minimal basis:** split the right sides into single attributes: A → B, A → C, A → D, A → E, A → F, A → G, C → B. A → B can be removed, because A → C and C → B already give it. Minimal basis G = {A → C, A → D, A → E, A → F, A → G, C → B}.
  2. **One relation per left side:** R1 = {A, C, D, E, F, G} and R2 = {C, B}.
  3. **Key check:** R1 contains the key A, so no extra relation is needed.
  4. R2 = {author_id, restaurant_id} is already in Staff (staff_id → restaurant_id).
- **After:** **Announcement**(announcement_id, author_id, message, announcement_type, is_active, created_at). restaurant_id and the *Posts* relationship are removed, because the restaurant comes from the author. Done in Sprint 1.
**Summary:** 29 relations in BCNF and 2 relations (OrderItem, TimeClockEvent) in 3NF on purpose. All 31 relations are at least in 3NF.
 
### 7.6 Fourth Normal Form and Multivalued Dependencies
 
**Definitions**
 
- **Multivalued dependency (MVD):** X ↠ Y means that for one value of X, the set of Y values does not depend on the other attributes.
- **4NF:** for every non-trivial MVD X ↠ Y, X is a superkey. A relation in 4NF is also in BCNF.
#### M1: Uses + Promotes in one table (4NF violation avoided)
 
If the two many-many relationships *Uses* and *Promotes* were stored in one table:
 
| menu_item_id | inventory_item_id | campaign_id |
|---|---|---|
| 1 (Burger) | 10 (Beef) | 100 (Summer) |
| 1 (Burger) | 10 (Beef) | 101 (Student) |
| 1 (Burger) | 11 (Bun) | 100 (Summer) |
| 1 (Burger) | 11 (Bun) | 101 (Student) |
 
- There are no non-trivial FDs, so the table is in BCNF, but **menu_item_id ↠ inventory_item_id** and **menu_item_id ↠ campaign_id**.
- Every ingredient has to be repeated for every campaign (2 × 2 = 4 rows). Adding a third campaign adds 2 rows instead of 1.
- **4NF decomposition on menu_item_id ↠ inventory_item_id:**
  - R1 = {menu_item_id, inventory_item_id}, which becomes RecipeLine
  - R2 = {menu_item_id, campaign_id}, which becomes CampaignItem
- **After:** **RecipeLine**(menu_item_id, inventory_item_id, qty_per_serving) and **CampaignItem**(campaign_id, menu_item_id), the design in Section 5.
#### M2: Order items and prep batches (looks like an MVD, but is not)
 
| order_id | menu_item_id | batch_no |
|---|---|---|
| 50 | Burger | 1 |
| 50 | Fries | 1 |
| 50 | Dessert | 2 |
 
- An order has many items and many batches, so it looks like order_id ↠ menu_item_id and order_id ↠ batch_no.
- **But this is not an MVD.** For an MVD, every item would have to appear with every batch (Dessert in batch 1 *and* 2). In a real kitchen, each item is cooked in **one specific** batch, so the two facts are not independent.
- So the correct model is an FD, not an MVD: each order line points to its ticket, order_id, line_no → ticket_id (*OnTicket*). This is why KitchenTicket is its own entity set instead of a list inside the order.
**4NF check:** apart from the case avoided in M1, no relation in Section 5 stores two independent multi-valued facts about the same key, so there are no non-trivial MVDs. Every relation in BCNF is therefore also in 4NF.
 
### 7.7 Projecting FDs and Minimal Bases
 
**Definitions**
 
- **Projecting FDs:** after splitting R into R1 and R2, the FDs of each Ri are found by computing the closure of every subset of Ri's attributes (using *all* the original FDs), keeping only the attributes that are in Ri, and removing trivial FDs.
- **Minimal basis:** a set of FDs where (1) every right side is a single attribute, (2) no FD can be removed, and (3) no attribute can be removed from a left side, without changing the closures.
#### Worked example: D4 PayRecord
 
R(A, B, C, D, E, F, G, H) with FDs A → B, C, D, E, F, G, H and C, D → E and E, F, G → H.
 
**Step 1: decompose on C, D → E**
- R1 = {C, D}⁺ = {C, D, E}
- R2 = {A, B, C, D, F, G, H}
**Step 2: project the FDs onto R2**
- {A}⁺ = all attributes → A → B, C, D, F, G, H
- {C, D}⁺ = {C, D, E} → only {C, D} is in R2, so it is trivial
- {C, D, F, G}⁺ = {C, D, E, F, G, H} → in R2 this gives **C, D, F, G → H**
- No smaller set determines H ({C, D, F}⁺, {D, F, G}⁺, … do not contain E, so H cannot be reached)
This FD is easy to miss: E, F, G → H cannot be used directly in R2 because E is gone, but projecting finds it through C, D → E.
 
**Step 3: minimal basis of R2**
- Split: A → B, A → C, A → D, A → F, A → G, A → H, C, D, F, G → H
- A → H can be removed, because A → C, A → D, A → F, A → G and C, D, F, G → H already give it
- F2 = {A → B, A → C, A → D, A → F, A → G, C, D, F, G → H}
**Step 4: check R2 again**
- {C, D, F, G}⁺ in R2 = {C, D, F, G, H}, not all attributes, so it is a BCNF violation
- Decompose: R21 = {C, D, F, G, H} (total pay is arithmetic, so it is not stored) and R22 = {A, B, C, D, F, G}
- R22 is the final **PayRecord**. R1 (gross pay) is also arithmetic and is not stored.
  
#### Minimal bases of all relations
 
 
**Staff and Labour**
 
| Relation | Letters | Minimal basis | Removed as redundant | Left sides reduced? |
|---|---|---|---|---|
| Restaurant | A = restaurant_id, B = name, C = address, D = phone, E = currency | A → B, C, D, E | none | single attribute |
| Role | A = restaurant_id, B = role_name, C = department | A, B → C | none | A or B alone does not determine C |
| Staff | A = staff_id, B = restaurant_id, C = role_name, D = name, E = email, F = phone, G = hire_date, H = is_active | A → B, C, D, E, F, G, H | none | single attribute |
| HourlyStaff | A = staff_id, B = hourly_rate | A → B | none | single attribute |
| SalariedStaff | A = staff_id, B = monthly_salary | A → B | none | single attribute |
| StaffCredential | A = staff_id, B = username, C = password_hash, D = force_reset, E = last_login_at | A → B, C, D, E<br>B → A | B → C, D, E (given by B → A and A → C, D, E) | single attributes |
| Shift | A = shift_id, B = staff_id, C = start_at, D = end_at, E = notes | A → B, C, D, E | none | single attribute |
| SwapRequest | A = swap_id, B = shift_id, C = cover_staff_id, D = decided_by, E = status, F = created_at | A → B, C, D, E, F | none | single attribute |
| TimeClockEvent | A = event_id, B = staff_id, C = shift_id, D = event_type, E = occurred_at, F = note | A → C, D, E, F<br>C → B<br>B, E → A | A → B (given by A → C and C → B) | B or E alone does not determine A |
| TimeOffRequest | A = request_id, B = staff_id, C = decided_by, D = start_date, E = end_date, F = hours, G = reason, H = status, I = created_at | A → B, C, D, E, F, G, H, I | none | single attribute |
| PayRecord | A = pay_record_id, B = staff_id, C = period_start, D = period_end, E = hours_worked, F = rate_snapshot, G = bonus, H = deductions | A → B, C, D, E, F, G, H<br>B, C → A | B, C → D, E, F, G, H (given by B, C → A) | B or C alone does not determine A |
| StaffingRequirement | A = requirement_id, B = restaurant_id, C = work_date, D = start_time, E = end_time, F = department, G = required_count | A → B, C, D, E, F, G<br>B, C, D, F → A | B, C, D, F → E, G (given by B, C, D, F → A) | no subset of {B, C, D, F} determines A |
 
**Menu and Inventory**
 
| Relation | Letters | Minimal basis | Removed as redundant | Left sides reduced? |
|---|---|---|---|---|
| MenuCategory | A = category_id, B = restaurant_id, C = name, D = sort_order | A → B, C, D<br>B, C → A | B, C → D (given by B, C → A) | B or C alone does not determine A |
| MenuItem | A = menu_item_id, B = category_id, C = name, D = price, E = is_available | A → B, C, D, E<br>B, C → A | B, C → D, E (given by B, C → A) | B or C alone does not determine A |
| InventoryItem | A = inventory_item_id, B = restaurant_id, C = name, D = unit, E = par_level, F = lead_time_days | A → B, C, D, E, F<br>B, C → A | B, C → D, E, F (given by B, C → A) | B or C alone does not determine A |
| RecipeLine | A = menu_item_id, B = inventory_item_id, C = qty_per_serving | A, B → C | none | A or B alone does not determine C (the quantity depends on both the dish and the ingredient) |
| StockMovement | A = movement_id, B = inventory_item_id, C = movement_type, D = quantity_delta, E = unit_cost, F = reason, G = occurred_at | A → B, C, D, E, F, G | none | single attribute |
 
**Front of House**
 
| Relation | Letters | Minimal basis | Removed as redundant | Left sides reduced? |
|---|---|---|---|---|
| DiningTable | A = table_id, B = restaurant_id, C = label, D = seats, E = section | A → B, C, D, E<br>B, C → A | B, C → D, E (given by B, C → A) | B or C alone does not determine A |
| Customer | A = customer_id, B = name, C = phone, D = email | A → B, C, D<br>C → A | C → B, D (given by C → A) | single attributes |
| Reservation | A = reservation_id, B = table_id, C = customer_id, D = reserved_for, E = party_size, F = status | A → B, C, D, E, F<br>B, D → A | B, D → C, E, F (given by B, D → A) | B or D alone does not determine A |
| CustomerOrder | A = order_id, B = restaurant_id, C = customer_id, D = channel, E = status, F = payment_type, G = tip, H = created_at, I = started_at, J = finished_at | A → B, C, D, E, F, G, H, I, J | none | single attribute |
| DineInOrder | A = order_id, B = table_id, C = server_id, D = party_size | A → B, C, D | none | single attribute |
| DeliveryOrder | A = order_id, B = delivery_address, C = delivery_notes, D = courier, E = external_order_ref | A → B, C, D, E | none | single attribute |
| KitchenTicket | A = ticket_id, B = order_id, C = batch_no, D = status, E = is_priority, F = created_at, G = completed_at | A → B, C, D, E, F, G<br>B, C → A | B, C → D, E, F, G (given by B, C → A) | B or C alone does not determine A |
| OrderItem | A = order_id, B = line_no, C = menu_item_id, D = ticket_id, E = quantity, F = unit_price, G = notes | A, B → C, D, E, F, G<br>D → A | none | A or B alone does not determine the line |
| Review | A = review_id, B = order_id, C = rating, D = comment, E = created_at | A → B, C, D, E<br>B → A | B → C, D, E (given by B → A) | single attributes |
 
**Marketing and Analytics**
 
| Relation | Letters | Minimal basis | Removed as redundant | Left sides reduced? |
|---|---|---|---|---|
| Campaign | A = campaign_id, B = restaurant_id, C = name, D = start_date, E = end_date, F = budget | A → B, C, D, E, F | none | single attribute |
| CampaignItem | A = campaign_id, B = menu_item_id | ∅ (no non-trivial FDs) | — | — |
| Announcement | A = announcement_id, B = author_id, C = message, D = announcement_type, E = is_active, F = created_at | A → B, C, D, E, F | none (restaurant_id was removed in Section 7.5, N3) | single attribute |
| WeatherObservation | A = restaurant_id, B = observed_date, C = temp_max, D = temp_min, E = condition, F = precipitation_mm | A, B → C, D, E, F | none | A or B alone does not determine C, D, E, F (the weather depends on both the restaurant and the date) |
| Insight | A = insight_id, B = restaurant_id, C = title, D = message, E = insight_type, F = created_at, G = expires_at | A → B, C, D, E, F, G | none | single attribute |
 
---
 
 
---
 
## 8. SQL Queries as Requirements
 
### 8.1 Query Requirements (S2-G1)
 
Each query requirement is written as a sentence and linked to the feature in Section 3 that needs it. To turn a requirement into a query, I follow the What / Where / How steps from the lectures: **what** the output should show (SELECT / π), **where** the data comes from (FROM / JOIN / ⋈), and **how** the rows are chosen and grouped (WHERE / HAVING / σ, GROUP BY / γ). The last column names the technique from the lectures that the query needs.
 
#### Staff and Labour
 
| # | Query requirement | Feature (Section 3.1) | Tables | Technique |
|---|---|---|---|---|
| Q1 | List every active staff member of a restaurant with their role and department. | Show which department each staff member works in | Staff, Role | Join on (restaurant_id, role_name) (⋈), WHERE (σ) |
| Q2 | Find the active staff members who have no shift scheduled next week. | Managers schedule shifts | Staff, Shift | Correlated NOT EXISTS (set difference ∖) |
| Q3 | Show one staff member's shifts for the coming week, earliest first. | Staff view their own schedule | Shift | WHERE on a date range (σ), ORDER BY |
| Q4 | List the pending swap requests with the shift time, the staff member who offered it, and the coworker who volunteered to cover it (if anyone has). | Managers approve or deny swaps | SwapRequest, Shift, Staff (twice) | Staff joined twice with renaming (ρ / AS), LEFT JOIN for requests with no cover yet |
| Q5 | Show the time-off requests that are still pending, oldest first, with the staff member's name. | Staff request time off; managers approve or reject it | TimeOffRequest, Staff | Join (⋈), WHERE (σ), ORDER BY |
| Q6 | Calculate the pay of each hourly staff member for a pay period (hours worked × rate + bonus − deductions). | Calculate each staff member's pay for a pay period | PayRecord, HourlyStaff, Staff | Arithmetic expression in SELECT (π) |
| Q7 | For each department and time slot on a given date, compare how many staff are needed with how many are scheduled, and show only the slots that are short. | Warn when a shift has fewer staff than needed | StaffingRequirement, Shift, Staff, Role | Join on overlapping times, GROUP BY + COUNT (γ), HAVING (σ on groups) |
| Q8 | For each staff member, calculate the hours they actually worked in a week from their clock-in and clock-out times. | Staff clock in and out of their shifts and log their breaks | TimeClockEvent | TimeClockEvent joined with itself (renaming) on the same shift, SUM (γ) |
| Q9 | Find the staff members who clocked in more than 10 minutes after their shift started. | Staff clock in and out of their shifts | TimeClockEvent, Shift, Staff | Join (⋈), WHERE with a time difference (σ) |
| Q10 | List the clock-ins that are not linked to any scheduled shift. | Staff clock in and out of their shifts | TimeClockEvent, Staff | WHERE shift_id IS NULL (the unscheduled case from Section 7.5, N2) |
| Q11 | Show the staff members who still have to reset their password, and those who have never logged in. | Staff log in to the app; new accounts must reset their password | StaffCredential, Staff | Join (⋈), WHERE with OR and IS NULL |
| Q12 | Find the active staff members who do not have a login account. | Staff log in to the app | Staff, StaffCredential | NOT IN subquery (set difference ∖) |
| Q13 | Show a restaurant's labour cost for a month, split into hourly staff and salaried staff. | Staff are paid either hourly or with a monthly salary | PayRecord, HourlyStaff, SalariedStaff, Staff | Two SUMs (γ) combined with UNION (∪); uses both isa subclasses |
| Q14 | List the roles of a restaurant that no staff member holds. | Managers create roles and assign each to a department | Role, Staff | Tuple NOT IN: (restaurant_id, role_name) NOT IN (subquery) |
| Q15 | Find the pairs of staff members whose shifts overlap on the same day. | Managers schedule shifts | Shift (twice), Staff (twice) | Self-join with renaming; s1.shift_id < s2.shift_id so each pair appears once (like h.id < a.id in the lecture) |
| Q16 | Find the swap requests that are still waiting for a coworker to cover them. | A coworker volunteers to cover an offered shift | SwapRequest, Shift, Staff | Join (⋈), WHERE cover_staff_id IS NULL |
| Q17 | Find the staff member who worked the most hours last month. | Calculate each staff member's pay for a pay period | PayRecord, Staff | GROUP BY, HAVING SUM(hours_worked) >= ALL (subquery) |
 
#### Menu and Inventory
 
| # | Query requirement | Feature (Section 3.2) | Tables | Technique |
|---|---|---|---|---|
| Q18 | Show the current stock of every ingredient, including ingredients that have never had a stock movement. | Show the current stock of each ingredient | InventoryItem, StockMovement | LEFT JOIN, SUM (γ), COALESCE for items with no rows |
| Q19 | List the ingredients whose current stock is below their par level. | Warn when stock falls below the par level | InventoryItem, StockMovement | GROUP BY (γ), HAVING SUM(quantity_delta) < par_level |
| Q20 | Show the total cost of wasted stock for each ingredient last month, from the highest to the lowest. | Log waste and stock-count adjustments | StockMovement, InventoryItem | WHERE movement_type = 'WASTE' (σ), SUM (γ), ORDER BY |
| Q21 | Find the menu items that do not have a recipe yet. | Define a recipe for each dish | MenuItem, RecipeLine | NOT IN subquery (set difference ∖) |
| Q22 | Show the menu items that are currently hidden from customers. | Managers add, edit, and hide menu items | MenuItem, MenuCategory | Join (⋈), WHERE is_available = FALSE |
| Q23 | List the supplier deliveries of the last 7 days with the total cost of each one. | Log supplier deliveries with their cost | StockMovement, InventoryItem | WHERE on type and date (σ), arithmetic in SELECT |
| Q24 | Show the profit margin of each dish (price minus ingredient cost), lowest margin first. | Calculate the ingredient cost of a dish | MenuItem, RecipeLine, StockMovement | Subquery in FROM (average cost per ingredient, then cost per dish), arithmetic, ORDER BY |
| Q25 | Find the 5 best-selling menu items of the last 30 days by quantity sold. | Show the menu grouped by category | OrderItem, CustomerOrder, MenuItem | GROUP BY, SUM (γ), ORDER BY + LIMIT |
| Q26 | Find the menu items that nobody ordered in the last 30 days. | Managers add, edit, and hide menu items | MenuItem, OrderItem, CustomerOrder | Correlated NOT EXISTS |
| Q27 | Find the best-selling menu item in each category. | Show the menu grouped by category | MenuItem, OrderItem | Correlated subquery with >= ALL (each item is only compared with items in its own category) |
| Q28 | Find the order lines that were sold at a different price than the item's current price (the price changed since). | Managers change prices | OrderItem, MenuItem | Tuple NOT IN: (menu_item_id, unit_price) NOT IN (SELECT menu_item_id, price …) |
 
#### Front of House
 
| # | Query requirement | Feature (Section 3.3) | Tables | Technique |
|---|---|---|---|---|
| Q29 | Show a restaurant's tables grouped by section, with the number of tables and seats in each section. | Show the restaurant's tables by section | DiningTable | GROUP BY, COUNT, SUM (γ) |
| Q30 | Find the tables of a restaurant that are free at a given date and time and have enough seats for the party. | Customers reserve a table; prevent double-booking a table | DiningTable, Reservation | WHERE seats ≥ party size (σ), NOT IN subquery (∖) |
| Q31 | Show the orders that are still not fulfilled more than 30 minutes after they were created. | Track order status from pending to fulfilled | CustomerOrder | WHERE with date arithmetic (σ) |
| Q32 | Count the orders and the revenue for each channel (in person, phone, online) on each day of the last week. | Take orders in person, by phone, or online | CustomerOrder, OrderItem | GROUP BY two attributes (γ), COUNT, SUM |
| Q33 | Show the average tip for each payment type. | Record the payment type and tip | CustomerOrder | GROUP BY, AVG (γ) |
| Q34 | Show the average preparation time (from start to finish) for each order channel. | Measure how long orders take to prepare | CustomerOrder | AVG of a time difference, GROUP BY (γ) |
| Q35 | Show the order history of a returning customer, found by their phone number, newest first. | Look up a returning customer's order history | Customer, CustomerOrder | Scalar subquery (phone is a key, so it returns exactly one customer_id), ORDER BY |
| Q36 | Find the customers whose name contains a given text. | Look up a returning customer's order history | Customer | LIKE (σ) |
| Q37 | Show the 10 customers who spent the most in total last month. | Look up a returning customer's order history | Customer, CustomerOrder, OrderItem | GROUP BY, SUM (γ), ORDER BY + LIMIT |
| Q38 | Find the customers who did not show up for 2 or more reservations. | Customers reserve a table for a date and time | Reservation, Customer | WHERE status = 'NO_SHOW', GROUP BY, HAVING COUNT(*) >= 2 |
| Q39 | Find the customers who have ordered every item in a category (e.g., tried all the desserts). | Look up a returning customer's order history | Customer, CustomerOrder, OrderItem, MenuItem | Relational division: NOT EXISTS inside NOT EXISTS |
| Q40 | Count the orders of each type: dine-in, delivery, and pickup (an order that is in neither subclass). | Handle pickup and delivery orders | CustomerOrder, DineInOrder, DeliveryOrder | Three counts combined with UNION (∪); pickup found with NOT EXISTS in both subclasses |
| Q41 | Rank the servers by the average rating of the dine-in orders they served, only for servers with at least 5 reviews. | Seat dine-in orders and assign a server; customers review an order | Review, DineInOrder, Staff | GROUP BY, HAVING COUNT(*) >= 5, AVG, ORDER BY |
 
#### Marketing and Analytics
 
| # | Query requirement | Feature (Section 3.4) | Tables | Technique |
|---|---|---|---|---|
| Q42 | List the campaigns that are running today with the menu items each one promotes. | A campaign promotes one or more menu items | Campaign, CampaignItem, MenuItem | Join (⋈), WHERE on a date range (end_date can be NULL) |
| Q43 | Show how much revenue each promoted menu item made during its campaign's dates. | Managers create marketing campaigns with a budget and dates | Campaign, CampaignItem, OrderItem, CustomerOrder | Join with a date range, SUM (γ) |
| Q44 | Find the menu items that were never promoted in any campaign. | A campaign promotes one or more menu items | MenuItem, CampaignItem | NOT IN subquery (∖) |
| Q45 | Show the active announcements for a restaurant, newest first (the restaurant comes from the author). | Managers post announcements; hide announcements that are no longer active | Announcement, Staff | Join (⋈), WHERE (σ), ORDER BY |
| Q46 | Show the average daily revenue for each weather condition. | Use sales and weather data to generate recommendations | WeatherObservation, CustomerOrder, OrderItem | Subquery in FROM (daily revenue), join, AVG (γ) |
| Q47 | For each weather condition, show what share of the orders were deliveries. | Use sales and weather data to generate recommendations | WeatherObservation, CustomerOrder, DeliveryOrder | LEFT JOIN, COUNT with a condition |
| Q48 | Count the orders for each hour of the day over the last 30 days to find the busiest hours. | Use sales and labour data to generate recommendations | CustomerOrder | GROUP BY HOUR(created_at), COUNT (γ), ORDER BY + LIMIT |
| Q49 | For each hour of a day, compare the number of staff on shift with the number of orders, to spot hours with too many or too few staff. | Use sales and labour data to generate recommendations | Shift, CustomerOrder | Two subqueries in FROM joined, GROUP BY |
| Q50 | Show the recommendations for a restaurant that have not expired yet, newest first. | Show recommendations until they expire | Insight | WHERE expires_at > the current time OR expires_at IS NULL |
| Q51 | For every restaurant, show its name with last month's revenue, number of orders, and average review rating. | Several restaurants use the same system | Restaurant, CustomerOrder, OrderItem, Review | Several joins, LEFT JOIN, GROUP BY (γ) |
 
---
 
### 8.2 SQL Features Used (S2-G4)
 
| Feature | Query | Why the query needs it |
|---|---|---|
| Inner join | Q1 | The department is stored in Role, not in Staff, so Staff must be joined with Role on (restaurant_id, role_name) |
| Outer join | Q4 | A swap request may not have a cover yet; an inner join would drop those requests, a LEFT JOIN keeps them with NULL |
| Outer join | Q7 | A time slot with nobody scheduled must still be counted (as 0); an inner join would drop it |
| Outer join + COALESCE | Q18 | An ingredient with no stock movements must still be listed; COALESCE shows its stock as 0 instead of NULL |
| GROUP BY + HAVING | Q7 | The number of scheduled staff is counted per time slot (GROUP BY), and only slots with fewer than needed are kept (HAVING, a condition on the group, not on a row) |
| GROUP BY + HAVING | Q17 | Hours are summed per staff member, and HAVING … >= ALL keeps only the one with the most |
| GROUP BY + HAVING | Q19, Q38, Q41 | Stock is summed per ingredient, no-shows counted per customer, reviews counted per server; HAVING keeps only the groups that pass the limit |
| Subquery (NOT EXISTS) | Q2, Q26 | "No shift next week" / "nobody ordered it" means no matching row exists, which is a set difference; NOT EXISTS checks this for each row |
| Subquery (NOT IN) | Q12, Q21, Q44 | The rows we want are the ids that are not in the other table (no login, no recipe, never promoted) |
| Subquery (tuple NOT IN) | Q14, Q28 | The pair must be compared: Role's key is (restaurant_id, role_name); a price change means the pair (menu_item_id, unit_price) is not in MenuItem |
| Scalar subquery | Q35 | Phone is a key, so the subquery returns exactly one customer_id, which can be compared with = |
| Correlated subquery with ALL | Q27 | Each item is compared only with the items of its own category |
| Subquery in FROM | Q24, Q46, Q49, Q51 | A value per group (average cost, daily revenue, orders per hour) must be calculated first, then joined like a table |
| Relational division | Q39 | "Ordered every dessert" is a "for all" question, written as NOT EXISTS inside NOT EXISTS |
| Set operation (UNION) | Q13 | Hourly and salaried pay are calculated differently (one per isa subclass), so the two results are calculated separately and combined |
| Set operation (UNION) | Q40 | Dine-in, delivery, and pickup orders are counted separately (one per subclass, and pickup is in neither), then combined |
| Self-join | Q8, Q15 | Q8 pairs a clock-in with a clock-out from the same table; Q15 compares two shifts from the same table |
| LIKE | Q36 | The search text can be anywhere in the name, so '%Lee%' is used |
| ORDER BY + LIMIT | Q25, Q37, Q48 | Only the top rows are needed (5 best sellers, 10 best customers, 3 busiest hours), so the rows are sorted and LIMIT keeps the first ones |
| Aggregate in every part | Staff and Labour: Q7, Q8, Q13, Q17; Menu and Inventory: Q18, Q19, Q20, Q24, Q25, Q27; Front of House: Q29, Q32, Q33, Q34, Q37, Q38, Q40, Q41; Marketing and Analytics: Q43, Q46, Q47, Q48, Q49, Q51 | Every part has questions about totals, counts, or averages per group (SUM, COUNT, AVG, MAX) |
| View | OwnerSales, EmployeeSchedule, OpenOrders, KitchenStock (`schema.sql`) | Each dashboard runs the same query many times; a view stores the query once (from Q32, Q3, Q31, Q18/Q19), and the app only adds the restaurant (and date) in WHERE. `view_query.sql` shows that each view returns the same rows as its query |
 
### 8.3 Constraints in Relational Algebra (S2-G6)
 
Every constraint is written as a query that must return no rows (= ∅). t1 ≠ t2 means the two rows differ in at least one attribute.
 
#### Keys (43)
 
| Relation | Constraint | RA |
|---|---|---|
| Restaurant | Primary key (restaurant_id) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1 ≠ t2](ρ[t1](Restaurant) × ρ[t2](Restaurant)) = ∅ |
| Role | Primary key (restaurant_id, role_name) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1.role_name = t2.role_name ∧ t1 ≠ t2](ρ[t1](Role) × ρ[t2](Role)) = ∅ |
| Staff | Primary key (staff_id) | σ[t1.staff_id = t2.staff_id ∧ t1 ≠ t2](ρ[t1](Staff) × ρ[t2](Staff)) = ∅ |
| HourlyStaff | Primary key (staff_id) | σ[t1.staff_id = t2.staff_id ∧ t1 ≠ t2](ρ[t1](HourlyStaff) × ρ[t2](HourlyStaff)) = ∅ |
| SalariedStaff | Primary key (staff_id) | σ[t1.staff_id = t2.staff_id ∧ t1 ≠ t2](ρ[t1](SalariedStaff) × ρ[t2](SalariedStaff)) = ∅ |
| StaffCredential | Primary key (staff_id) | σ[t1.staff_id = t2.staff_id ∧ t1 ≠ t2](ρ[t1](StaffCredential) × ρ[t2](StaffCredential)) = ∅ |
| StaffCredential | UNIQUE (username) | σ[t1.username = t2.username ∧ t1.staff_id ≠ t2.staff_id](ρ[t1](StaffCredential) × ρ[t2](StaffCredential)) = ∅ |
| Shift | Primary key (shift_id) | σ[t1.shift_id = t2.shift_id ∧ t1 ≠ t2](ρ[t1](Shift) × ρ[t2](Shift)) = ∅ |
| SwapRequest | Primary key (swap_id) | σ[t1.swap_id = t2.swap_id ∧ t1 ≠ t2](ρ[t1](SwapRequest) × ρ[t2](SwapRequest)) = ∅ |
| TimeClockEvent | Primary key (event_id) | σ[t1.event_id = t2.event_id ∧ t1 ≠ t2](ρ[t1](TimeClockEvent) × ρ[t2](TimeClockEvent)) = ∅ |
| TimeClockEvent | UNIQUE (staff_id, occurred_at) | σ[t1.staff_id = t2.staff_id ∧ t1.occurred_at = t2.occurred_at ∧ t1.event_id ≠ t2.event_id](ρ[t1](TimeClockEvent) × ρ[t2](TimeClockEvent)) = ∅ |
| TimeOffRequest | Primary key (request_id) | σ[t1.request_id = t2.request_id ∧ t1 ≠ t2](ρ[t1](TimeOffRequest) × ρ[t2](TimeOffRequest)) = ∅ |
| PayRecord | Primary key (pay_record_id) | σ[t1.pay_record_id = t2.pay_record_id ∧ t1 ≠ t2](ρ[t1](PayRecord) × ρ[t2](PayRecord)) = ∅ |
| PayRecord | UNIQUE (staff_id, period_start) | σ[t1.staff_id = t2.staff_id ∧ t1.period_start = t2.period_start ∧ t1.pay_record_id ≠ t2.pay_record_id](ρ[t1](PayRecord) × ρ[t2](PayRecord)) = ∅ |
| StaffingRequirement | Primary key (requirement_id) | σ[t1.requirement_id = t2.requirement_id ∧ t1 ≠ t2](ρ[t1](StaffingRequirement) × ρ[t2](StaffingRequirement)) = ∅ |
| StaffingRequirement | UNIQUE (restaurant_id, work_date, department, start_time) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1.work_date = t2.work_date ∧ t1.department = t2.department ∧ t1.start_time = t2.start_time ∧ t1.requirement_id ≠ t2.requirement_id](ρ[t1](StaffingRequirement) × ρ[t2](StaffingRequirement)) = ∅ |
| MenuCategory | Primary key (category_id) | σ[t1.category_id = t2.category_id ∧ t1 ≠ t2](ρ[t1](MenuCategory) × ρ[t2](MenuCategory)) = ∅ |
| MenuCategory | UNIQUE (restaurant_id, name) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1.name = t2.name ∧ t1.category_id ≠ t2.category_id](ρ[t1](MenuCategory) × ρ[t2](MenuCategory)) = ∅ |
| MenuItem | Primary key (menu_item_id) | σ[t1.menu_item_id = t2.menu_item_id ∧ t1 ≠ t2](ρ[t1](MenuItem) × ρ[t2](MenuItem)) = ∅ |
| MenuItem | UNIQUE (category_id, name) | σ[t1.category_id = t2.category_id ∧ t1.name = t2.name ∧ t1.menu_item_id ≠ t2.menu_item_id](ρ[t1](MenuItem) × ρ[t2](MenuItem)) = ∅ |
| InventoryItem | Primary key (inventory_item_id) | σ[t1.inventory_item_id = t2.inventory_item_id ∧ t1 ≠ t2](ρ[t1](InventoryItem) × ρ[t2](InventoryItem)) = ∅ |
| InventoryItem | UNIQUE (restaurant_id, name) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1.name = t2.name ∧ t1.inventory_item_id ≠ t2.inventory_item_id](ρ[t1](InventoryItem) × ρ[t2](InventoryItem)) = ∅ |
| RecipeLine | Primary key (menu_item_id, inventory_item_id) | σ[t1.menu_item_id = t2.menu_item_id ∧ t1.inventory_item_id = t2.inventory_item_id ∧ t1 ≠ t2](ρ[t1](RecipeLine) × ρ[t2](RecipeLine)) = ∅ |
| StockMovement | Primary key (movement_id) | σ[t1.movement_id = t2.movement_id ∧ t1 ≠ t2](ρ[t1](StockMovement) × ρ[t2](StockMovement)) = ∅ |
| DiningTable | Primary key (table_id) | σ[t1.table_id = t2.table_id ∧ t1 ≠ t2](ρ[t1](DiningTable) × ρ[t2](DiningTable)) = ∅ |
| DiningTable | UNIQUE (restaurant_id, label) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1.label = t2.label ∧ t1.table_id ≠ t2.table_id](ρ[t1](DiningTable) × ρ[t2](DiningTable)) = ∅ |
| Customer | Primary key (customer_id) | σ[t1.customer_id = t2.customer_id ∧ t1 ≠ t2](ρ[t1](Customer) × ρ[t2](Customer)) = ∅ |
| Customer | UNIQUE (phone) | σ[t1.phone = t2.phone ∧ t1.customer_id ≠ t2.customer_id](ρ[t1](Customer) × ρ[t2](Customer)) = ∅ |
| Reservation | Primary key (reservation_id) | σ[t1.reservation_id = t2.reservation_id ∧ t1 ≠ t2](ρ[t1](Reservation) × ρ[t2](Reservation)) = ∅ |
| Reservation | UNIQUE (table_id, reserved_for) | σ[t1.table_id = t2.table_id ∧ t1.reserved_for = t2.reserved_for ∧ t1.reservation_id ≠ t2.reservation_id](ρ[t1](Reservation) × ρ[t2](Reservation)) = ∅ |
| CustomerOrder | Primary key (order_id) | σ[t1.order_id = t2.order_id ∧ t1 ≠ t2](ρ[t1](CustomerOrder) × ρ[t2](CustomerOrder)) = ∅ |
| DineInOrder | Primary key (order_id) | σ[t1.order_id = t2.order_id ∧ t1 ≠ t2](ρ[t1](DineInOrder) × ρ[t2](DineInOrder)) = ∅ |
| DeliveryOrder | Primary key (order_id) | σ[t1.order_id = t2.order_id ∧ t1 ≠ t2](ρ[t1](DeliveryOrder) × ρ[t2](DeliveryOrder)) = ∅ |
| KitchenTicket | Primary key (ticket_id) | σ[t1.ticket_id = t2.ticket_id ∧ t1 ≠ t2](ρ[t1](KitchenTicket) × ρ[t2](KitchenTicket)) = ∅ |
| KitchenTicket | UNIQUE (order_id, batch_no) | σ[t1.order_id = t2.order_id ∧ t1.batch_no = t2.batch_no ∧ t1.ticket_id ≠ t2.ticket_id](ρ[t1](KitchenTicket) × ρ[t2](KitchenTicket)) = ∅ |
| OrderItem | Primary key (order_id, line_no) | σ[t1.order_id = t2.order_id ∧ t1.line_no = t2.line_no ∧ t1 ≠ t2](ρ[t1](OrderItem) × ρ[t2](OrderItem)) = ∅ |
| Review | Primary key (review_id) | σ[t1.review_id = t2.review_id ∧ t1 ≠ t2](ρ[t1](Review) × ρ[t2](Review)) = ∅ |
| Review | UNIQUE (order_id) | σ[t1.order_id = t2.order_id ∧ t1.review_id ≠ t2.review_id](ρ[t1](Review) × ρ[t2](Review)) = ∅ |
| Campaign | Primary key (campaign_id) | σ[t1.campaign_id = t2.campaign_id ∧ t1 ≠ t2](ρ[t1](Campaign) × ρ[t2](Campaign)) = ∅ |
| CampaignItem | Primary key (campaign_id, menu_item_id) | σ[t1.campaign_id = t2.campaign_id ∧ t1.menu_item_id = t2.menu_item_id ∧ t1 ≠ t2](ρ[t1](CampaignItem) × ρ[t2](CampaignItem)) = ∅ |
| Announcement | Primary key (announcement_id) | σ[t1.announcement_id = t2.announcement_id ∧ t1 ≠ t2](ρ[t1](Announcement) × ρ[t2](Announcement)) = ∅ |
| WeatherObservation | Primary key (restaurant_id, observed_date) | σ[t1.restaurant_id = t2.restaurant_id ∧ t1.observed_date = t2.observed_date ∧ t1 ≠ t2](ρ[t1](WeatherObservation) × ρ[t2](WeatherObservation)) = ∅ |
| Insight | Primary key (insight_id) | σ[t1.insight_id = t2.insight_id ∧ t1 ≠ t2](ρ[t1](Insight) × ρ[t2](Insight)) = ∅ |
 
#### Foreign keys (41)
 
| Relation | Constraint | RA |
|---|---|---|
| Role | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](Role) ∖ π[restaurant_id](Restaurant) = ∅ |
| Staff | (restaurant_id, role_name) → Role(restaurant_id, role_name) | π[restaurant_id, role_name](Staff) ∖ π[restaurant_id, role_name](Role) = ∅ |
| HourlyStaff | (staff_id) → Staff(staff_id) | π[staff_id](HourlyStaff) ∖ π[staff_id](Staff) = ∅ |
| SalariedStaff | (staff_id) → Staff(staff_id) | π[staff_id](SalariedStaff) ∖ π[staff_id](Staff) = ∅ |
| StaffCredential | (staff_id) → Staff(staff_id) | π[staff_id](StaffCredential) ∖ π[staff_id](Staff) = ∅ |
| Shift | (staff_id) → Staff(staff_id) | π[staff_id](Shift) ∖ π[staff_id](Staff) = ∅ |
| SwapRequest | (shift_id) → Shift(shift_id) | π[shift_id](SwapRequest) ∖ π[shift_id](Shift) = ∅ |
| SwapRequest | (cover_staff_id) → Staff(staff_id) | π[cover_staff_id](σ[cover_staff_id IS NOT NULL](SwapRequest)) ∖ π[staff_id](Staff) = ∅ |
| SwapRequest | (decided_by) → Staff(staff_id) | π[decided_by](σ[decided_by IS NOT NULL](SwapRequest)) ∖ π[staff_id](Staff) = ∅ |
| TimeClockEvent | (staff_id) → Staff(staff_id) | π[staff_id](TimeClockEvent) ∖ π[staff_id](Staff) = ∅ |
| TimeClockEvent | (shift_id) → Shift(shift_id) | π[shift_id](σ[shift_id IS NOT NULL](TimeClockEvent)) ∖ π[shift_id](Shift) = ∅ |
| TimeOffRequest | (staff_id) → Staff(staff_id) | π[staff_id](TimeOffRequest) ∖ π[staff_id](Staff) = ∅ |
| TimeOffRequest | (decided_by) → Staff(staff_id) | π[decided_by](σ[decided_by IS NOT NULL](TimeOffRequest)) ∖ π[staff_id](Staff) = ∅ |
| PayRecord | (staff_id) → Staff(staff_id) | π[staff_id](PayRecord) ∖ π[staff_id](Staff) = ∅ |
| StaffingRequirement | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](StaffingRequirement) ∖ π[restaurant_id](Restaurant) = ∅ |
| MenuCategory | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](MenuCategory) ∖ π[restaurant_id](Restaurant) = ∅ |
| MenuItem | (category_id) → MenuCategory(category_id) | π[category_id](MenuItem) ∖ π[category_id](MenuCategory) = ∅ |
| InventoryItem | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](InventoryItem) ∖ π[restaurant_id](Restaurant) = ∅ |
| RecipeLine | (menu_item_id) → MenuItem(menu_item_id) | π[menu_item_id](RecipeLine) ∖ π[menu_item_id](MenuItem) = ∅ |
| RecipeLine | (inventory_item_id) → InventoryItem(inventory_item_id) | π[inventory_item_id](RecipeLine) ∖ π[inventory_item_id](InventoryItem) = ∅ |
| StockMovement | (inventory_item_id) → InventoryItem(inventory_item_id) | π[inventory_item_id](StockMovement) ∖ π[inventory_item_id](InventoryItem) = ∅ |
| DiningTable | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](DiningTable) ∖ π[restaurant_id](Restaurant) = ∅ |
| Reservation | (table_id) → DiningTable(table_id) | π[table_id](Reservation) ∖ π[table_id](DiningTable) = ∅ |
| Reservation | (customer_id) → Customer(customer_id) | π[customer_id](Reservation) ∖ π[customer_id](Customer) = ∅ |
| CustomerOrder | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](CustomerOrder) ∖ π[restaurant_id](Restaurant) = ∅ |
| CustomerOrder | (customer_id) → Customer(customer_id) | π[customer_id](σ[customer_id IS NOT NULL](CustomerOrder)) ∖ π[customer_id](Customer) = ∅ |
| DineInOrder | (order_id) → CustomerOrder(order_id) | π[order_id](DineInOrder) ∖ π[order_id](CustomerOrder) = ∅ |
| DineInOrder | (table_id) → DiningTable(table_id) | π[table_id](DineInOrder) ∖ π[table_id](DiningTable) = ∅ |
| DineInOrder | (server_id) → Staff(staff_id) | π[server_id](σ[server_id IS NOT NULL](DineInOrder)) ∖ π[staff_id](Staff) = ∅ |
| DeliveryOrder | (order_id) → CustomerOrder(order_id) | π[order_id](DeliveryOrder) ∖ π[order_id](CustomerOrder) = ∅ |
| KitchenTicket | (order_id) → CustomerOrder(order_id) | π[order_id](KitchenTicket) ∖ π[order_id](CustomerOrder) = ∅ |
| OrderItem | (order_id) → CustomerOrder(order_id) | π[order_id](OrderItem) ∖ π[order_id](CustomerOrder) = ∅ |
| OrderItem | (menu_item_id) → MenuItem(menu_item_id) | π[menu_item_id](OrderItem) ∖ π[menu_item_id](MenuItem) = ∅ |
| OrderItem | (ticket_id) → KitchenTicket(ticket_id) | π[ticket_id](σ[ticket_id IS NOT NULL](OrderItem)) ∖ π[ticket_id](KitchenTicket) = ∅ |
| Review | (order_id) → CustomerOrder(order_id) | π[order_id](Review) ∖ π[order_id](CustomerOrder) = ∅ |
| Campaign | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](Campaign) ∖ π[restaurant_id](Restaurant) = ∅ |
| CampaignItem | (campaign_id) → Campaign(campaign_id) | π[campaign_id](CampaignItem) ∖ π[campaign_id](Campaign) = ∅ |
| CampaignItem | (menu_item_id) → MenuItem(menu_item_id) | π[menu_item_id](CampaignItem) ∖ π[menu_item_id](MenuItem) = ∅ |
| Announcement | (author_id) → Staff(staff_id) | π[author_id](Announcement) ∖ π[staff_id](Staff) = ∅ |
| WeatherObservation | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](WeatherObservation) ∖ π[restaurant_id](Restaurant) = ∅ |
| Insight | (restaurant_id) → Restaurant(restaurant_id) | π[restaurant_id](Insight) ∖ π[restaurant_id](Restaurant) = ∅ |
 
#### CHECK constraints (34)
 
| Relation | Constraint | RA |
|---|---|---|
| HourlyStaff | chk_hourly_rate | σ[¬(hourly_rate > 0)](HourlyStaff) = ∅ |
| SalariedStaff | chk_monthly_salary | σ[¬(monthly_salary > 0)](SalariedStaff) = ∅ |
| Shift | chk_shift_time | σ[¬(end_at > start_at)](Shift) = ∅ |
| SwapRequest | chk_swap_decided | σ[¬(status = 'PENDING' ∨ decided_by IS NOT NULL)](SwapRequest) = ∅ |
| SwapRequest | chk_swap_cover | σ[¬(status ≠ 'APPROVED' ∨ cover_staff_id IS NOT NULL)](SwapRequest) = ∅ |
| TimeOffRequest | chk_timeoff_dates | σ[¬(end_date ≥ start_date)](TimeOffRequest) = ∅ |
| TimeOffRequest | chk_timeoff_hours | σ[¬(hours > 0)](TimeOffRequest) = ∅ |
| TimeOffRequest | chk_timeoff_decided | σ[¬(status = 'PENDING' ∨ decided_by IS NOT NULL)](TimeOffRequest) = ∅ |
| PayRecord | chk_pay_period | σ[¬(period_end ≥ period_start)](PayRecord) = ∅ |
| PayRecord | chk_pay_amounts | σ[¬(hours_worked ≥ 0 ∧ rate_snapshot ≥ 0 ∧ bonus ≥ 0 ∧ deductions ≥ 0)](PayRecord) = ∅ |
| StaffingRequirement | chk_staffing_time | σ[¬(end_time > start_time)](StaffingRequirement) = ∅ |
| StaffingRequirement | chk_staffing_count | σ[¬(required_count > 0)](StaffingRequirement) = ∅ |
| MenuItem | chk_menu_price | σ[¬(price ≥ 0)](MenuItem) = ∅ |
| InventoryItem | chk_inventory_levels | σ[¬(par_level ≥ 0 ∧ lead_time_days ≥ 0)](InventoryItem) = ∅ |
| RecipeLine | chk_recipe_qty | σ[¬(qty_per_serving > 0)](RecipeLine) = ∅ |
| StockMovement | chk_movement_sign | σ[¬((movement_type = 'RECEIVE' ∧ quantity_delta > 0) ∨ (movement_type ∈ {'CONSUME', 'WASTE'} ∧ quantity_delta < 0) ∨ (movement_type = 'ADJUST' ∧ quantity_delta ≠ 0))](StockMovement) = ∅ |
| StockMovement | chk_movement_cost | σ[¬(unit_cost ≥ 0)](StockMovement) = ∅ |
| DiningTable | chk_table_seats | σ[¬(seats > 0)](DiningTable) = ∅ |
| Reservation | chk_reservation_party | σ[¬(party_size > 0)](Reservation) = ∅ |
| CustomerOrder | chk_order_tip | σ[¬(tip ≥ 0)](CustomerOrder) = ∅ |
| CustomerOrder | chk_order_times | σ[¬(started_at ≥ created_at ∧ finished_at ≥ started_at)](CustomerOrder) = ∅ |
| DineInOrder | chk_dinein_party | σ[¬(party_size > 0)](DineInOrder) = ∅ |
| DeliveryOrder | chk_delivery_ref | σ[¬(courier ≠ 'UBER_EATS' ∨ external_order_ref IS NOT NULL)](DeliveryOrder) = ∅ |
| KitchenTicket | chk_ticket_batch | σ[¬(batch_no ≥ 1)](KitchenTicket) = ∅ |
| KitchenTicket | chk_ticket_times | σ[¬(completed_at ≥ created_at)](KitchenTicket) = ∅ |
| OrderItem | chk_item_line | σ[¬(line_no ≥ 1)](OrderItem) = ∅ |
| OrderItem | chk_item_quantity | σ[¬(quantity > 0)](OrderItem) = ∅ |
| OrderItem | chk_item_price | σ[¬(unit_price ≥ 0)](OrderItem) = ∅ |
| Review | chk_review_rating | σ[¬(1 ≤ rating ∧ rating ≤ 5)](Review) = ∅ |
| Campaign | chk_campaign_dates | σ[¬(end_date ≥ start_date)](Campaign) = ∅ |
| Campaign | chk_campaign_budget | σ[¬(budget ≥ 0)](Campaign) = ∅ |
| WeatherObservation | chk_weather_temp | σ[¬(temp_max ≥ temp_min)](WeatherObservation) = ∅ |
| WeatherObservation | chk_weather_precip | σ[¬(precipitation_mm ≥ 0)](WeatherObservation) = ∅ |
| Insight | chk_insight_expiry | σ[¬(expires_at > created_at)](Insight) = ∅ |
 
#### Trigger rules (6)
 
| Trigger | Rule | RA |
|---|---|---|
| T1, T2 | An order line's menu item is from the order's restaurant | σ[o.restaurant_id ≠ c.restaurant_id](OrderItem ⋈ ρ[o](CustomerOrder) ⋈ MenuItem ⋈ ρ[c](MenuCategory)) = ∅ |
| T3, T4 | A dine-in order's table is from the order's restaurant | σ[o.restaurant_id ≠ t.restaurant_id](DineInOrder ⋈ ρ[o](CustomerOrder) ⋈ ρ[t](DiningTable)) = ∅ |
| T3, T4 | A dine-in order's server works at the order's restaurant | σ[o.restaurant_id ≠ s.restaurant_id](DineInOrder ⋈ ρ[o](CustomerOrder) ⋈[server_id = s.staff_id] ρ[s](Staff)) = ∅ |
| T5 | *Contains* (1,n): every order has an order item | π[order_id](CustomerOrder) ∖ π[order_id](OrderItem) = ∅ |
| T5 | *OnTicket* (1,n): every kitchen ticket has an order item | π[ticket_id](KitchenTicket) ∖ π[ticket_id](σ[ticket_id IS NOT NULL](OrderItem)) = ∅ |
| T6 | *Promotes* (1,n): every campaign has a menu item | π[campaign_id](Campaign) ∖ π[campaign_id](CampaignItem) = ∅ |


 ### 8.4 Transactions, Recovery, and Isolation (F-G1)

`transactions.sql` has 8 procedures. In each one, the writes that belong together run as one transaction:

| Procedure | Module | Writes in one transaction | Bad test | What happens |
|---|---|---|---|---|
| P1 `place_order` | Front of House | 1 CustomerOrder + 2 OrderItem | The second item is from the other restaurant | Trigger T1 stops the second item; ROLLBACK also undoes the order and the first item |
| P2 `fire_ticket` | Front of House | 1 KitchenTicket + UPDATE 2 OrderItem lines | Line 5 of order 7 does not exist | No error, but ROW_COUNT() is 1, not 2, so the procedure does ROLLBACK (like the seat booking example in the lecture) |
| P3 `start_campaign` | Marketing and Analytics | 1 Campaign + 2 CampaignItem | Menu item 999 does not exist | The foreign key stops it; ROLLBACK also undoes the campaign and the first item |
| P4 `approve_swap` | Staff and Labour | UPDATE SwapRequest + UPDATE Shift | The cover staff already has a shift at the same time | The swap stays PENDING and the shift stays with the original staff member |
| P5 `approve_time_off` | Staff and Labour | Read Shift, then UPDATE TimeOffRequest | The staff member has a shift on those days | The request stays PENDING |
| P6 `cook_order` | Menu and Inventory | UPDATE CustomerOrder + INSERT StockMovement (one CONSUME row for each ingredient of each line) | An ingredient would go below 0 (3 Fish and Chips need 0.6 kg of cod, only 0.2 kg is left) | The order stays PENDING and no stock is taken out |
| P7 `finish_order` | Front of House | UPDATE KitchenTicket + UPDATE CustomerOrder | An item of the order was never sent to the kitchen | The tickets and the order do not change |
| P8 `book_table` | Front of House | Read Reservation, then INSERT Reservation | A booking 30 minutes after another one on the same table | The second booking is refused |

MySQL does not undo the earlier statements of a transaction by itself when one statement fails. So each procedure has an error handler (`DECLARE EXIT HANDLER FOR SQLEXCEPTION`) that runs ROLLBACK.

**Result (`transactions_output.txt`):** every good run commits and every bad run rolls back. Shift 5 moved to Chloe, but shift 1 is still Ben's; time-off request 1 is APPROVED, but request 4 is still PENDING; order 20 is CONFIRMED with 3 stock movements, but order 960 is still PENDING with 0 movements and the cod is still 0.20 kg; order 21 is FULFILLED, but order 20 is not; table 2 has 1 booking on Nov 20, not 2. The last check finds 0 orders without items, 0 tickets without items, and 0 broken campaigns.

**Note on ids.** A rolled-back insert still uses up its id, so there are gaps in the order ids. This is normal in MySQL. It is not a consistency problem, because no rule in the schema says ids cannot have gaps.

#### Logging the place-an-order transaction

Transaction T is P1 with good data. It writes 3 elements:
- O = CustomerOrder (906, restaurant 1, IN_PERSON, PENDING, 2026-11-08 13:00)
- L1 = OrderItem (906, line 1, Burger, 2, 18.00)
- L2 = OrderItem (906, line 2, Cheesecake, 1, 9.00)

Before T, none of these rows exist, so their old value is "none".

| Undo log | Redo log | Undo/redo log |
|---|---|---|
| <START T> | <START T> | <START T> |
| <T, O, none> | <T, O, order 906> | <T, O, none, order 906> |
| <T, L1, none> | <T, L1, line 1> | <T, L1, none, line 1> |
| <T, L2, none> | <T, L2, line 2> | <T, L2, none, line 2> |
| OUTPUT(O), OUTPUT(L1), OUTPUT(L2) | <COMMIT T>, then FLUSH LOG | <COMMIT T> can be anywhere |
| <COMMIT T>, then FLUSH LOG | OUTPUT(O), OUTPUT(L1), OUTPUT(L2) | OUTPUT(O), OUTPUT(L1), OUTPUT(L2) |

- **Undo log (rules U1, U2):** the old value goes to the log before the row goes to disk, and <COMMIT T> is written only after all 3 rows are on disk.
- **Redo log (rule R1):** the new values and <COMMIT T> must be on disk before any row goes to disk.
- **Undo/redo log (rule UR1):** the old and new value go to the log before the row goes to disk, and <COMMIT T> can come before or after the rows.

#### Recovery after a crash at 3 points

| Crash point | Undo log | Redo log | Undo/redo log |
|---|---|---|---|
| **1. Before <COMMIT T> is on disk** | T is not committed. Read the log backwards and set L2, L1, O back to "none" (delete any of them that reached disk), then write <ABORT T> | T is not committed, so do nothing. By rule R1, none of its rows reached disk | T is not committed, so undo it (latest first) |
| **2. <COMMIT T> is on disk, but not all rows are** | Cannot happen: rule U2 writes <COMMIT T> only after all rows are on disk | T is committed, so redo it: write O, L1, L2 from the log (earliest first) | T is committed, so redo it |
| **3. Everything is on disk** | T is committed, so there is nothing to undo | T is committed; redo writes the same values again, which is safe | Redo writes the same values again, which is safe |

In every case the database ends with the **whole** order (order + 2 items) or with **no** order, never an order without items.

**In MySQL:** InnoDB keeps a redo log and undo logs, so it works like undo/redo logging. `innodb_flush_log_at_trx_commit = 1` (`transactions_output.txt`) means the log is flushed to disk at every COMMIT, so a committed order is not lost in a crash.

#### Isolation

Some transactions first **check** something and then **write** based on what they saw. If two of them run at the same time, both can pass the check before either one writes.

- **Two hosts book table 2 for overlapping times.** X = the bookings of table 2 within 2 hours of the new booking.
- **Two cooks use the last cod.** X = the cod stock (0.20 kg left; one Fish and Chips needs 0.20 kg).

Both have the same schedule:

R1(X) R2(X) W1(X) W2(X)

- The conflicts are R1(X)–W2(X), R2(X)–W1(X), and W1(X)–W2(X) (same element, at least one is a write).
- To make it serial as T1 then T2, R2(X) would have to move after W1(X), but they are a conflict, so they cannot be swapped.
- To make it serial as T2 then T1, R1(X) would have to move after W2(X), but they are also a conflict.
- So the schedule is **not conflict-serialisable**: both hosts book the table, or both cooks take the cod and the stock goes below 0.

**The fix.** Both procedures lock the parent row before they check:
- **P8 `book_table`** runs `SELECT ... FROM DiningTable WHERE table_id = ? FOR UPDATE` first. A second host booking the same table has to wait until the first one commits, and then the check sees the new booking.
- **P6 `cook_order`** runs `SELECT ... FROM InventoryItem WHERE inventory_item_id IN (the order's ingredients) FOR UPDATE` first. A second cook has to wait, and then sees the stock the first cook already took out.

With the lock, the schedule becomes L1 R1(X) W1(X) COMMIT1, then L2 R2(X), which is serial (T1 then T2). SERIALIZABLE would also stop both problems, but both transactions would read with shared locks and then both try to write, so MySQL would cancel one of them as a deadlock and the application would have to retry it. Locking only the one table or ingredient row is simpler, and other tables and ingredients can still be used at the same time.

| Transactions | Level | Why |
|---|---|---|
| Dashboard queries and views (Q1–Q51, V1–V4) | READ ONLY (`view_query.sql`) | They never write. Read-only transactions cannot have a conflict, so they are always conflict-serialisable. A write inside one fails ("Cannot execute statement in a READ ONLY transaction", `view_output.txt`) |
| P1 `place_order`, P3 `start_campaign` | REPEATABLE READ (default) | They only insert new rows; keys, foreign keys, and triggers check the rest |
| P2 `fire_ticket`, P7 `finish_order` | REPEATABLE READ (default) | UPDATE locks the rows it changes, and the check is done inside the same transaction |
| P6 `cook_order`, P8 `book_table` | REPEATABLE READ + `SELECT ... FOR UPDATE` on the parent row | Check-then-write: the lock makes them run one after another for the same ingredient or table |
| P4 `approve_swap`, P5 `approve_time_off` | REPEATABLE READ (default) | Also check-then-write, but not locked yet (Section 10, item 3) |

### 8.5 User Authorisation (F-G2)

Three MySQL users, one for each type of staff. Each one gets only the privileges they need. Privileges are passed down: root → owner → manager → server (`Authorisation/`).

| User | Gets privileges from | What they can do | What they cannot do |
|---|---|---|---|
| owner_user | root | ALL PRIVILEGES on the restaurant database, WITH GRANT OPTION | (nothing denied in this database) |
| manager_user | owner | SELECT on every table (WITH GRANT OPTION); INSERT/UPDATE on Shift, SwapRequest, TimeOffRequest, StaffingRequirement, MenuItem; INSERT on StockMovement; INSERT on Reservation and EXECUTE on `place_order` (both WITH GRANT OPTION) | Delete staff, change pay records, drop tables |
| server_user | manager | SELECT on only 4 columns of Staff (staff_id, restaurant_id, name, role_name) and 2 columns of Customer (customer_id, name); SELECT on MenuItem, MenuCategory, DiningTable, and the views OpenOrders and EmployeeSchedule; SELECT/INSERT on Reservation; EXECUTE on `place_order` | See staff phone or email, see pay records, change prices, add order lines directly, delete orders, give privileges to anyone |

**Privileges on columns and views.** The server can read staff names but not their phone or email. `SELECT name, phone FROM Staff` fails for the column ("SELECT command denied ... for column 'phone'"), and even `SELECT * FROM Staff` fails, because * asks for every column. The server can still see their schedule through the EmployeeSchedule view, which only shows names.

**Privileges on procedures.** The server has no INSERT privilege on OrderItem, so it cannot add order lines directly. It can still place an order with `CALL place_order(...)`, because the procedure runs with its creator's privileges. So the only way a server can add an order is the transaction from F-G1, which always saves the order and its items together.

**Tests (`security_output.txt`):** 7 allowed statements all work (2 for the manager, 5 for the server). 10 statements that should be denied all fail with "command denied" (3 for the manager, 7 for the server).

#### Grant diagram and REVOKE

Before the REVOKE:

root → owner (ALL **) → manager (SELECT ** on all tables; INSERT ** on Reservation; EXECUTE ** on place_order) → server (SELECT on some columns; INSERT on Reservation; EXECUTE on place_order)

(** = WITH GRANT OPTION)

Then the owner revokes the manager's INSERT on Reservation and EXECUTE on `place_order`.

- **In the lecture:** `REVOKE ... CASCADE` would also remove the privileges the manager gave to the server, because they depend on the manager's privileges.
- **In MySQL:** `REVOKE ... CASCADE` is a syntax error; MySQL has no CASCADE or RESTRICT for REVOKE. Without it, only the manager loses the privileges. The server **keeps** them: after the REVOKE, the server can still take a booking and still run `place_order` (`security_after_revoke.sql`).

After the REVOKE:

root → owner (ALL **) → manager (SELECT ** on all tables only) · server (still INSERT on Reservation and EXECUTE on place_order, but no longer connected to a grantor who has them)

So in MySQL, taking privileges back from a person does **not** take back what they already gave away. The owner has to revoke them from the server too (Section 10, item 4).

### 8.6 Indexes and Query Plans (F-G3)

`Indexes/big_data.sql` adds 20,000 orders (2 items each, 29 orders a day over 689 days) and 6,300 shifts, so the tables are big enough for indexes to matter. A newer order always has a bigger order_id, like in the real application. `Indexes/index_test.sql` runs EXPLAIN on 5 queries before and after adding 3 B+-tree indexes (`Indexes/index_output.txt`).

| Table | T(R) rows | B(R) pages (16 KB) | Rows per page |
|---|---|---|---|
| CustomerOrder | 20,027 | 97 | about 206 |
| OrderItem | 40,050 | 161 | about 249 |
| Shift | 6,310 | 18 | about 350 |

**Indexes added:**
- `idx_order_created` on CustomerOrder(created_at)
- `idx_order_restaurant_created` on CustomerOrder(restaurant_id, created_at)
- `idx_shift_start` on Shift(start_at)

#### EXPLAIN before and after

| Query | Before: type (rows read) | After: type, index (rows read) | Real rows |
|---|---|---|---|
| I1 (Q51): last month's revenue, all restaurants | ALL (20,242) | range, idx_order_created (912) | 912 |
| I2 (Q32): one restaurant, last week | ref on the restaurant_id foreign key (10,023) | range, idx_order_restaurant_created (111) | 111 |
| I3 (Q48): one restaurant, last 30 days | ref on the restaurant_id foreign key (10,023) | range, idx_order_restaurant_created (453), "Using index" | 453 |
| I4 (Q49) with `DATE(created_at) = '2026-11-02'` | ALL (20,242) | index, idx_order_created (19,450): every index entry is still read | 32 |
| I4 rewritten as `created_at >= '2026-11-02' AND created_at < '2026-11-03'` | — | range, idx_order_created (32) | 32 |
| I5 (Q2/Q3): shifts of next week | ALL (6,310) | range, idx_shift_start (70) | 70 |

- **Before the indexes**, I2 and I3 already used the index MySQL made for the restaurant_id foreign key, but there are only 2 restaurants, so it still reads half of the table (10,023 rows). The index on (restaurant_id, created_at) goes straight to the right restaurant **and** the right dates.
- **I4:** the B+-tree is sorted by created_at, not by DATE(created_at), so MySQL cannot search it and must read every entry. Writing the same condition as a range on created_at lets MySQL use it.
- **I3 and I4 show "Using index":** the index already has every column the query needs (restaurant_id, created_at, and the primary key order_id), so MySQL never reads the table pages (a covering index).
- **The join with OrderItem** is an index-loop join in every query: for each order, MySQL looks up its items in the OrderItem primary key B+-tree (ref, PRIMARY).

#### I/O cost (External Memory model)

One page read = 1 I/O. A secondary index entry is about 25 bytes, so one 16 KB page holds about 650 entries, and the 20,027 entries fit in about 31 leaf pages under one root: **height 2**. The table itself is stored in its primary key B+-tree (clustered by order_id), also height 2.

| Query | Table scan | With the index | Why |
|---|---|---|---|
| I1 (912 rows) | 97 | about 2 + 2 + 2 + 5 = **11** | 2 to go down the index, 2 leaf pages, 2 to go down the table, 5 pages of rows (912 / 206). The rows are next to each other because newer orders have bigger order_ids |
| I2 (111 rows) | 97 (or more with the foreign key index) | about 2 + 1 + 2 + 2 = **7** | The orders of both restaurants are mixed, so 111 orders of restaurant 1 sit on about 2 pages |
| I3 (453 rows) | 97 | about 2 + 1 = **3** | Covering index: no table pages at all |
| I4 with DATE() | 97 | about 2 + 31 = **33** | Every leaf page of the index is read |
| I4 as a range | 97 | about 2 + 1 = **3** | Covering index, 32 rows on 1 leaf page |
| I5 (70 rows) | 18 | about 2 + 1 + 2 + 1 = **6** | 70 shifts sit on 1 page (350 rows per page) |

#### Logical and physical query plans

The estimates use the statistics from the lecture: T(R) = number of rows, V(R, x) = number of different values of x. A selection x = c keeps T(R) / V(R, x) rows. For a date range, I assume the orders are spread evenly over the 689 days, so a range of d days keeps d / 689 of the rows. A join R ⋈ S on x has T(R) · T(S) / max(V(R, x), V(S, x)) rows.

Statistics: T(CustomerOrder) = 20,027, V(CustomerOrder, restaurant_id) = 2, V(CustomerOrder, order_id) = 20,027; T(OrderItem) = 40,050, V(OrderItem, order_id) = 20,027, V(OrderItem, menu_item_id) = 12; T(MenuItem) = 12, V(MenuItem, menu_item_id) = 12.

**P1: Q32**, orders and revenue of restaurant 1 last week (7 days).

- Plan A (as written in SQL): σ[restaurant_id = 1 ∧ last week](CustomerOrder ⋈ OrderItem)
- Plan B (selection pushed down): σ[restaurant_id = 1 ∧ last week](CustomerOrder) ⋈ OrderItem

| Step | Plan A estimate | Plan B estimate | Real |
|---|---|---|---|
| CustomerOrder ⋈ OrderItem | 20,027 · 40,050 / 20,027 = 40,050 | — | 40,050 |
| σ restaurant_id = 1 | 40,050 / 2 = 20,025 | 20,027 / 2 = 10,014 | 10,023 orders |
| σ last week | 20,025 · 7 / 689 = 203 | 10,014 · 7 / 689 = 102 | 111 orders |
| ⋈ OrderItem | — | 102 · 40,050 / 20,027 = 204 | 218 |
| **Sum of intermediate results** | **60,278** | **10,320** | |

Plan B is about 6 times smaller. The physical plan MySQL chose (EXPLAIN I2) does even better: IndexScan on (restaurant_id, created_at) does both selections at once (about 102 rows), then an index-loop join on the OrderItem primary key (about 204 rows), so the sum is only about **306**.

**P2: Q25**, best-selling items of restaurant 1 in the last 30 days.

- Plan A: σ[restaurant_id = 1 ∧ last 30 days]((CustomerOrder ⋈ OrderItem) ⋈ MenuItem)
- Plan B: (σ[restaurant_id = 1 ∧ last 30 days](CustomerOrder) ⋈ OrderItem) ⋈ MenuItem

| Step | Plan A estimate | Plan B estimate | Real |
|---|---|---|---|
| CustomerOrder ⋈ OrderItem | 40,050 | — | 40,050 |
| ⋈ MenuItem | 40,050 · 12 / max(12, 12) = 40,050 | — | 40,050 |
| σ restaurant and 30 days | 40,050 / 2 · 30 / 689 = 872 | 20,027 / 2 · 30 / 689 = 436 | 453 orders |
| ⋈ OrderItem | — | 436 · 40,050 / 20,027 = 872 | 906 |
| ⋈ MenuItem | — | 872 · 12 / 12 = 872 | 902 |
| **Sum** | **80,972** | **2,180** | |

**P3: Q51**, last month's revenue (31 days) of every restaurant.

| Step | Plan A: σ(CustomerOrder ⋈ OrderItem) | Plan B: σ(CustomerOrder) ⋈ OrderItem | Real |
|---|---|---|---|
| CustomerOrder ⋈ OrderItem | 40,050 | — | 40,050 |
| σ last month | 40,050 · 31 / 689 = 1,802 | 20,027 · 31 / 689 = 901 | 912 orders |
| ⋈ OrderItem | — | 901 · 40,050 / 20,027 = 1,802 | 1,823 |
| **Sum** | **41,852** | **2,703** | |

In all 3 queries, pushing the selections down below the join makes the intermediate results 6 to 37 times smaller. The estimates are within 10% of the real counts, because the test data really is spread evenly over the dates. With real data (busier weekends, a busier restaurant), the estimates would be less exact, and a histogram would help.

### 8.7 NULL Tests (F-G4)

`Nulls/null_tests.sql` adds one row with a NULL for each test and runs the query before and after. Everything is inside one transaction that is rolled back at the end, so the sample data does not change (`Nulls/null_tests_output.txt`).

**NOT IN.** NOT IN returns no rows at all if the subquery returns a NULL, because `x NOT IN (…, NULL)` is never TRUE. Q12, Q14, Q21, Q28, Q30, and Q44 use NOT IN, but every subquery column they use is NOT NULL or part of a primary key: trying to insert a NULL into each of them fails (**6/6** "cannot be null"). So these 6 queries are safe. To show the problem, N1 asks for "kitchen tickets with no items" with NOT IN on OrderItem.ticket_id, which **can** be NULL (lines not sent to the kitchen yet): NOT IN finds **0** tickets, but NOT EXISTS finds the **1** empty ticket.

| Test | Query | NULL row added | Before → after | Fix |
|---|---|---|---|---|
| N1 | "tickets with no items" | an empty ticket | NOT IN: 0 (wrong) | NOT EXISTS: 1 |
| N2 | Q29 tables by section | a table with no section | 3 groups → a 4th group called NULL | `COALESCE(section, 'No section')` |
| N3 | Q33 average tip by payment type | a fulfilled order with no payment type | 4 groups → a 5th group called NULL | `COALESCE(payment_type, 'NOT RECORDED')` |
| N4 | Q34 average prep time by channel | a finished order with no start time | PHONE 4 → 5 orders, but the average stays 20.5: COUNT counts the order, AVG skips its NULL time | `AND started_at IS NOT NULL`: back to 4 orders |
| N5 | Q20 waste cost | 5 wasted patties with no unit cost | Beef Patty stays 12.00: SUM skips the NULL, so the waste is hidden | adds `COUNT(*) - COUNT(unit_cost) AS rows_without_cost` = 1 |
| N6 | Q24 dish margin | a new ingredient in the Burger with no known cost | margin stays 13.01, as if the ingredient were free | if any ingredient has no cost, the margin is NULL (unknown) |
| N7 | Q8 hours worked | Ben clocks in and out with no shift (shift_id is NULL) | Ben stays 8.05 hours: NULL = NULL is not TRUE in a join, so his 4 extra hours are lost | not fixed: kept as a limitation (Section 10, item 6) |

**Also found:** a CHECK passes when its condition is NULL, because NULL is not FALSE. So `chk_order_times` (started_at ≥ created_at AND finished_at ≥ started_at) did not stop the order in N4, which is finished but never started (Section 10, item 7).
 
## 9. Implementation

All files were run on MySQL 8.4 in Command Prompt, from the main folder. Some files change the data, so they must run in this order:

```
mysql -u root < schema.sql
mysql -u root -t --force < seed.sql > test_output.txt 2>&1
mysql -u root -t < staff_query.sql > staff_output.txt
mysql -u root -t < menu_query.sql > menu_output.txt
mysql -u root -t < foh_query.sql > foh_output.txt
mysql -u root -t < marketing_query.sql > marketing_output.txt
mysql -u root -t --force < view_query.sql > view_output.txt 2>&1
mysql -u root -t < null_check.sql > null_output.txt
mysql -u root -t --force < NULL\null_tests.sql > NULL\null_tests_output.txt 2>&1

mysql -u root -t < transactions.sql > transactions_output.txt

mysql -u root -t < Authorisation\security_setup.sql > Authorisation\security_output.txt 2>&1
mysql -u owner_user -powner370 -t < Authorisation\security_owner.sql >> Authorisation\security_output.txt 2>&1
mysql -u manager_user -pmanager370 -t --force < Authorisation\security_manager.sql >> Authorisation\security_output.txt 2>&1
mysql -u server_user -pserver370 -t --force < Authorisation\security_server.sql >> Authorisation\security_output.txt 2>&1
mysql -u owner_user -powner370 -t --force < Authorisation\security_revoke.sql >> Authorisation\security_output.txt 2>&1
mysql -u server_user -pserver370 -t < Authorisation\security_after_revoke.sql >> Authorisation\security_output.txt 2>&1

mysql -u root < schema.sql
mysql -u root --force < seed.sql > nul 2>&1
mysql -u root -t < Index\big_data.sql > Index\big_data_output.txt
mysql -u root -t < Index\index_test.sql > Index\index_output.txt
```

| File | Contents | Expected result |
|---|---|---|
| `schema.sql` | DDL for the 31 relations: 41 foreign keys, NOT NULL, 34 named CHECK constraints, 4 views, and 6 triggers | Loads with 0 errors |
| `seed.sql` | Sample data for two restaurants (Harbour Grill, Kebab Corner) in all four parts, a rule check, and the constraint tests (rolled back at the end). Run with `--force` | 62 errors, all from the test section |
| `staff_query.sql`, `menu_query.sql`, `foh_query.sql`, `marketing_query.sql` | Q1–Q51, each with its RA as a comment | Every query returns at least 1 row |
| `view_query.sql` | Reads the 4 dashboard views (V1–V4), then a READ ONLY transaction (F-G1) | Each view returns the same rows as its query; the write in the READ ONLY transaction fails |
| `null_check.sql` | Sprint 1, G3: NULLs in the old one-table design vs. the new subclass tables (N1–N8) | 2, 7, 14, 20, then 0, 0, 0, 0 |
| `NULL/null_tests.sql` | F-G4: 7 NULL tests with before, after, and fixed results (rolled back at the end) | 6 errors (the NOT IN columns refuse NULL) |
| `transactions.sql` | F-G1: 8 procedures (P1–P8), each tested with good and bad data | Every good run commits, every bad run rolls back; last check 0 0 0; `innodb_flush_log_at_trx_commit` = 1 |
| `Authorisation/security_*.sql` (6 files) | F-G2: 3 users, the grant chain, tests, and the REVOKE | 11 errors: 3 manager denials, 7 server denials, 1 CASCADE |
| `Index/big_data.sql` | F-G3: 20,000 orders and 6,300 shifts. Run last, because it changes the other results | 20027 orders, 40050 order items, 6310 shifts |
| `Index/index_test.sql` | F-G3: EXPLAIN on 5 queries before and after 3 indexes | Real rows 912, 111, 453, 32, 70 |
| `*_output.txt` | The saved output of each file above | — |

 
## 10. Known Limitations
 
1. **Cross-restaurant consistency.** Every row belongs to one restaurant, so each restaurant's data stays separate. Two options were compared: adding restaurant_id to the connecting tables breaks BCNF, so the tables stay in BCNF and the rule is enforced by **triggers T1–T4** (Sprint 2): an order line must use a menu item of the order's restaurant, and a dine-in order must use a table and a server of the order's restaurant. Other connections (for example, a reservation's table and customer, or a shift's staff member and a staffing requirement) are still only checked by the application, which always filters by the logged-in restaurant.
   
2. **"At least one" rules for new rows.** Triggers T5–T6 stop the last item of an order, a kitchen ticket, or a campaign from being deleted. They cannot stop a new order, ticket, or campaign from being empty for a moment, because the parent row is inserted before its children. The application inserts the parent and its children together, and the rule check in `seed.sql` shows that the sample data has no empty parents.

3. 3. **Not every check-then-write procedure is locked (Staff and Labour).** P4 `approve_swap` and P5 `approve_time_off` check something (the cover staff is free; the staff member has no shift) and then write, but they do not lock any row yet. Two managers could approve two swaps to the same cover staff at overlapping times. **Fix:** the same `SELECT ... FOR UPDATE` as P6 and P8, on the cover staff's (or the staff member's) Staff row.

4. **REVOKE does not cascade in MySQL (Staff and Labour).** When the owner revokes a privilege from the manager, the staff the manager gave it to keep it (Section 8.5). MySQL has no `REVOKE ... CASCADE`. **Kept:** the owner revokes from each user directly; MySQL roles could make this easier.

5. **Hours worked without a scheduled shift are not counted (Staff and Labour).** Q8 pairs a clock-in with a clock-out on the same shift_id. For an unscheduled clock-in, shift_id is NULL, and NULL = NULL is not TRUE in a join, so those hours are lost (Section 8.7, N7). Q10 lists these clock-ins, but they are not paid. **Fix:** pair unscheduled clock-ins and clock-outs by staff member and day instead of by shift.

6. **A stock movement can have no cost (Menu and Inventory).** unit_cost can be NULL, so SUM and AVG skip it: the waste cost (Q20) is too low, and a dish's margin (Q24) looks too high, as if the ingredient were free (Section 8.7, N5 and N6). **Kept:** the supplier's price is sometimes not known when a delivery arrives; Q20 and Q24 now show when a cost is missing. A CHECK such as `movement_type NOT IN ('RECEIVE', 'WASTE') OR unit_cost IS NOT NULL` would make it required.

7. **A CHECK passes when its condition is NULL (Front of House).** `chk_order_times` did not stop an order that is finished but was never started, because `finished_at ≥ started_at` is NULL, not FALSE (Section 8.7, N4). **Fix:** add `finished_at IS NULL OR started_at IS NOT NULL` to the CHECK.

8. **Privileges are per type of user, not per restaurant (Front of House).** The server user can read the OpenOrders view, but the view shows the open orders of **both** restaurants (Section 8.5). GRANT cannot choose rows. **Fix:** one MySQL user per staff member and a table that maps each user to a restaurant, then views that filter with `CURRENT_USER()`; until then, the application filters by restaurant.

9. **The OwnerSales view cannot use the date index (Marketing and Analytics).** The owner dashboard filters the view by `day`, which is `DATE(created_at)`. This is the same problem as I4 in Section 8.6: an index on created_at cannot be used through DATE(), so on 20,000 orders the view reads every order. **Fix:** for date filters, query CustomerOrder with a range on created_at (as in I4), or add a day column.


 
## 11. Use of Generative AI and Prior Work
 
**Prior work.** The original Prisma schema and application were written organically by Caner Kaan Balseven during an entrepreneurship co-op term, before this course. Everything in this document and repository is a redesign done for CSC 370. In Addition, 'schema.sql' was kind of already implemented in my co-op work term; I only converted the tables Prisma ORM to SQL and did not focus on NULL values at first; NOT NULL / NULL were added in Sprint 1. 
 
**Generative AI.**
 
- **Claude (Anthropic)** was used to review the original schema for unseen relations, and draft this document (wording, structure idea and confirming the logic). Additionally, asked to AI how to meet better with course rubric to match with A+ as well as BCNF Verification is generated by AI. Also, AI is used to guide me to do the assignment step by step in the most meaningful and the fastest way; so I used it for planning also did not follow blindly I did other things before what I should do according to AI. Moreover, even though I mapped competencies to what i did, I also got help from AI to match them in a perfect way and actually understood what i did in a level-wise category. In sprint 2, I first wrote my version of SQL code and relational algebra but because it was complicated and I had to verify it, I used Claude to be sure. Also seed.sql is fully AI generated as I believe this was not requirement of the class/project. I also used it to make more query requirements however then I removed 22 of them as they were unnecessary in terms of the business-scope. 
  
  
**How the team verified the work.** Because the team worked through the functional dependencies and decompositions ourselves, using AI did not replace developing the course competencies. However, I still believe there will be problems about them especially after implementing the whole data entities. I will need to confirm them with TA. Additionally, because it is my idea, technically there is no right or wrong way to do it explicitly; I might need to reestablish the relationships etc. based on what we are going to implement as a functionality to the project. In sprint 2, I studied the logic and the keywords, which was also beyond the class scope. So, I believe I learned more than what is required in the class. 
 
---
 
## 12. References
 
- Chester, S. (2026). *CSC 370 lecture slides:* Storing Data with SQL; Retrieving Data with SQL; Conceptual Design; Multiplicity; FDs and Keys; BCNF Decomposition; Constraints in Relational Algebra; Weak Entity Sets & Inheritance; Improving Conceptual Designs; ERDs to FDs; Projecting FDs; Third Normal Form; 4NF & Multivalued Dependencies; SELECT-FROM-WHERE; Grouping and Aggregation; Subqueries 1 and 2; ACID Properties; Transactions & Atomicity; Logging & Durability; Isolation Levels; User Authorisation; The External Memory Model; B+-Tree Indexes; Logical Query Plans; Physical Query Plans. University of Victoria.

 
  **Videos**
- making IT simple. (4 years ago - current year 2026). *Functional Dependency in DBMS* [Video]. YouTube. https://youtu.be/fZ41WtisQgo
- making IT simple. (5 years ago - current year 2026). *Normalization in DBMS | Insertion, Updation & Deletion Anomalies* [Video]. YouTube. https://youtu.be/UF0UHCX-z0E
- Decomplexify. (4 years ago - current year 2026). *Learn Database Normalization - 1NF, 2NF, 3NF, 4NF, 5NF* [Video]. YouTube. https://youtu.be/GFQaEYEc8_8
- Decomplexify. (4 years ago - current year 2026). *Learn Boyce-Codd Normal Form (BCNF)* [Video]. YouTube. https://youtu.be/VWnKUKH4tLg
   
