<!-- ===================== COVER PAGE ===================== -->
 
<p align="center">
  <br><br>
  <b>CSC 370: Database Systems</b><br>
  University of Victoria · Fall 2026
  <br><br><br>
</p>
<h1 align="center">Restaurant Management Database</h1>
<h3 align="center">Design Document: Final Submission (Transactions, Security, and Query Performance)</h3>
 
<p align="center">
  <br><br>
  <b>Group 47</b><br>
  Caner Kaan Balseven V01074078<br>
  <br><br>
  <b>TA-Client:</b> Nikhil Partap Singh Dhillon <br>
  <b>Instructor:</b> Sean Chester
  <br><br>
  <b>Current version:</b> 4.0 · Final Submission · December 08, 2026
  <br><br>
</p>
### Version History
 
| Version | Sprint | Date | Commit | Summary |
|---|---|---|---|---|
| 1.0 | Project Kickoff | October 4, 2026 | [3e80d50](https://github.com/ckaan/LutinRestaurantDatabase/tree/3e80d5078ac2d8ac66e3346d299b412badb4e019) | Requirements, first ERD (16 entity sets, 21 relationships), relational schema (18 relations), keys, FDs, BCNF decompositions D1–D2, `schema.sql` |
| 2.0 | Sprint 1 | October 18, 2026 | [8774519](https://github.com/ckaan/LutinRestaurantDatabase/tree/8774519485d413aaa8274b8e5e902ec98c465720) | Complete ERD (29 entity sets, 35 relationships, (min, max)), inheritance and weak entity sets, 31 relations, decompositions D1–D8, 3NF/4NF checks, projected FDs and minimal bases, schema.sql with foreign keys and NOT NULL |
| 3.0 | Sprint 2 | November 8, 2026 | [7d0a1bb](https://github.com/ckaan/LutinRestaurantDatabase/tree/7d0a1bb397af3b6f4341f48c43346c662d8fb359) | 51 query requirements with RA and SQL; `seed.sql` for two restaurants with a rule check and 62 constraint tests; 34 CHECK constraints, 6 triggers, 4 views; every key, foreign key, CHECK, and trigger rule in RA (124 rules); isa styles and Batini check; ERD fixed to match the DDL |
| 4.0 | Final Submission | December 08, 2026 | see Brightspace submission | 8 transactions in stored procedures with ROLLBACK, undo/redo logs and recovery, row locks for isolation, READ ONLY dashboards; 3 MySQL users with table, column, view, and procedure privileges and a REVOKE test; 20,000-order test data, 3 B+-tree indexes with EXPLAIN before and after, I/O costs, and 3 query plans with size estimates; NULL tests for every NOT IN, COUNT/AVG, and nullable join |
 
<div style="page-break-after: always;"></div>
---
 
## Table of Contents
 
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
  - [8.8 Changing Data with Subqueries]
- [9. Implementation]
- [10. Known Limitations]
- [11. Use of Generative AI and Prior Work]
- [12. References]
----
 
## 1. Project Background
 
During an entrepreneurship co-op term, I built a restaurant management platform, which has four dashboards (Owner, Employee, Order-system, and Kitchen Display). The platform ran on PostgreSQL through Prisma ORM, and its schema grew organically while we were building features quickly. As a result, the original schema has several design problems, which can be listed as attributes copied between tables, derived values stored as data, JSON blobs instead of relations, missing foreign keys, and money stored as floating-point numbers. The main idea of the project is having meaningful data points, which will be used to calculate statistical and meaningful results in order to improve small and mid-size restaurants by giving recommendations to the manager/owner. However, applying those recommendations is up to the owner/manager.
 
In this project, I redesign that database properly, the way it should be done in industry, by using the methods of CSC 370:
 
1. Write the requirements.
2. Build a conceptual schema as an ERD with identifiers and multiplicities.
3. Map the ERD to a relational schema.
4. Identify the functional dependencies and keys.
5. Normalize to BCNF.
6. Implement the result in MySQL with hand-written DDL.

The original application has about 35 Prisma models. In Sprint 1, I completed the design for all parts of the system; then, in Sprint 2, I turned the design into tested queries, constraints, views, and triggers. Consequently, the Final submission focuses on making the database safe and fast for real use, which can be listed as transactions, recovery, and isolation; users with only the privileges that they need; and indexes and query plans that are tested on 20,000 orders.
 
## 2. Final Submission Goals

**Final Submission: Transactions, Security, and Query Performance.** In this part of the project, I focus on **Back-end Engineering** (transactions, recovery, isolation, and user access), **DA** (how fast the queries run and how NULLs change their results), and **Data Modelling, Level 3** (finding the weak spots of the schema).

These goals come from the plan at the end of Sprint 2. However, after the lectures on ACID, transactions, logging and recovery, isolation, user authorisation, the External Memory model, B+-trees, and query plans, I updated them. Moreover, I merged the isolation goal into the transactions goal, and I dropped three goals because they would not change the database; the reasons are explained below.

### 2.1 Goals and Success Criteria

| Goal | Limitation it fixes | Competency | Success criterion | Status | Evidence |
|---|---|---|---|---|---|
| **F-G1.** Use transactions for writes that go together, show how the log saves them after a crash, and stop two transactions from breaking each other | When a new order, kitchen ticket, or campaign is added, the parent row goes in first and its items come after; so, for a moment, it has no items. In addition, I trusted MySQL to keep the committed orders after a crash without showing how, and two hosts could book the same table for overlapping times | BE L1: ensures a database never enters an inconsistent state (ACID, transactions, logging and recovery, isolation) | I will write transactions in `transactions.sql` that save everything with good data and undo everything with one bad row. Each one runs in a small procedure that rolls back when there is an error, due to the fact that MySQL does not undo the earlier statements by itself. Moreover, I will write the undo, redo, and undo/redo log for placing an order, and show how the database recovers after a crash at different moments. Lastly, I will lock the row in the procedures that check something before they write, so two cooks or two hosts cannot both pass the check; also, the dashboards will run as read-only transactions | **Met** | `transactions.sql` has a procedure for every part of the system. Every good run saves, every bad run is undone, and no order, ticket, or campaign is left half done (`transactions_output.txt`). The logs and the recovery steps are written in the document. Moreover, booking the same table too close to another booking is refused, and cooking an order without enough stock is refused. Writing inside a read-only transaction fails (`view_output.txt`), and MySQL writes its log to disk at every COMMIT |
| **F-G2.** Give each user only the access they need | Any user could read and change any table and column; only the app kept the restaurants apart | BE: Basic Security (User Authorisation) | I will make an owner, a manager, and a server user. The owner passes privileges to the manager, and the manager passes some of them to the server. Every statement that a user should not run must fail, and every allowed one must work | **Met** | The `Authorisation` folder. Every allowed statement works, and every statement that should be denied fails (`security_output.txt`). The server can see the staff names but not their phone or email, can only add an order through the place-order procedure, and can change Harbour Grill orders only through a view; moving an order out of the view is refused by WITH CHECK OPTION. When the owner takes the privileges back from the manager, the server keeps what the manager already gave it, because MySQL has no CASCADE for REVOKE |
| **F-G3.** Make the most used queries faster, and explain why with I/O costs and query plans | The only indexes were the ones that MySQL makes for keys and foreign keys; so, a date filter read the whole table. Additionally, the sample data was too small for an index to matter | DA: Analysing Query Algorithms (External Memory model, B+-tree indexes, logical and physical query plans) | I will make a much bigger copy of the data. Then, I will add B+-tree indexes and compare EXPLAIN before and after for the most used queries. Moreover, I will count the pages that a table scan reads against the pages that the index reads. For a few join queries, I will push the selections down and estimate the size of each step with T(R) and V(R, x); then, I will compare them with the real counts | **Met** | `big_data.sql` makes about two years of orders and shifts. After the indexes, every tested query reads only the rows it needs instead of the whole table or half of it, and the guess of MySQL matches the real count. A query that wraps the date in DATE() cannot use the index until it is rewritten as a range. The index reads a few pages where a table scan reads the whole table; moreover, pushing the selections down makes the in-between results many times smaller, with estimates close to the real counts (`index_output.txt`) |
| **F-G4.** Check what NULLs do to my query results | My queries were only tested on rows with no NULLs in the columns they compare; however, NOT IN, COUNT, AVG, GROUP BY, and joins act differently when there is a NULL | DA: SQL Queries (NULLs) | For every query that uses NOT IN, COUNT or AVG on a column that can be NULL, or a join on such a column, I will add one row with a NULL and compare the result before and after. If the result changes, I will fix the query or explain why | **Met** | My NOT IN queries are safe, because the columns they check can never be NULL. On a column that can be NULL, however, NOT IN gives the wrong answer, and NOT EXISTS fixes it. Some queries changed with a NULL row, which can be listed as a new NULL group, an average that ignores a row, a cost that disappears, and hours that are not counted. I fixed all of them except the hours, which I explained in the NULL tests (`null_tests.sql`, `null_tests_output.txt`) |
| **F-G5.** Find other limitations in the database | Known Limitations only listed the problems that I already knew about | DM L3: systematically evaluates strengths and weaknesses of a schema | I will add new limitations that I find while testing the other goals, and each one will have a fix or a reason why it is kept | **Met** | New limitations were added for Front of House and Marketing and Analytics, which I found while I was testing the privileges and the indexes |

**Result:** All goals are met.

**Module coverage.** Every lecture since Sprint 2 has a goal:

| Module / lecture | Goal | How it is measured |
|---|---|---|
| ACID Properties, Atomic Transactions | F-G1 | Transactions save everything with good data and undo everything with bad data |
| Logging & Recovery | F-G1 | Undo, redo, and undo/redo log for placing an order, and recovery after a crash |
| Isolation | F-G1 | A schedule that is not conflict-serialisable, row locks that fix it, and read-only dashboards |
| User Authorisation | F-G2 | Owner, manager, and server users; privileges on tables, columns, views, and procedures; the grant diagram before and after a REVOKE |
| External Memory Model, B+-Tree Indexes | F-G3 | EXPLAIN before and after the indexes, and the pages a table scan reads compared with the index |
| Logical and Physical Query Plans | F-G3 | Selections pushed down in join queries, with size estimates compared with the real counts |
| SQL Queries (remaining lessons) | F-G4 | NOT IN, COUNT, AVG, and joins tested with a NULL row |
| Improving Conceptual Designs | F-G5 | New limitations found while testing the other goals |
| Database Modification | Sprint 2 feedback | INSERT, UPDATE, and DELETE with subqueries, before and after (`modify.sql`) |

### 2.2 Missed Goals and Past Goals

**Missed goals:** none.

**Answers to the Sprint 2 feedback**

| Feedback | What I did |
|---|---|
| A new order can still be left without items | The place-order procedure saves the order and its items in one transaction; so, when one item fails, the order is undone too, and no empty order is left |
| Complex-predicate inserts and deletes were not shown | `modify.sql` copies next week's shifts with INSERT … SELECT and NOT EXISTS, hides menu items with an UPDATE whose subquery reads a view, and deletes repeat no-shows with a DELETE whose subquery reads the same table |
| No before-and-after index comparison | F-G3: EXPLAIN before and after the indexes on 20,000 orders |
| Isolation and log recovery | F-G1: undo, redo, and undo/redo logs, recovery after a crash, and row locks |
| Privilege revocation and a write through a privileged view | F-G2: REVOKE from the manager, and a server who can change orders only through a view WITH CHECK OPTION |
| B+-tree I/O, equivalent logical plans, and selection pushdown | F-G3: pages read with and without the index, and three queries with the selections pushed down |

**Changes to the plan from Sprint 2**

| Goal in the Sprint 2 plan | What happened | Why |
|---|---|---|
| Choose an isolation level | **Merged into F-G1** | The isolation work lives in the same procedures as the transactions; so, it is measured together. Instead of a live demo in two MySQL windows, the procedures now lock their row, and their tests show that it works |
| Answer Kickoff questions 3 and 4 | **Dropped** | I decided that it is redundant, because every decomposition already names the FD that causes the problem and the anomaly that it removes. Consequently, I spent the time on the new modules, which change the database and the code |
| Fix the ERD gaps from the Batini check | **Dropped** | Only the readability of the figure needs improvement; the (min, max) values are already in the relationship tables, and the ERD matches the DDL since Sprint 2. Redrawing the figure would not change the schema or any query, so I decided that it is not needed for this submission |
| SQL injection test | **Dropped** | It is not part of the User Authorisation lecture. Therefore, the security goal now follows the lecture: privileges on columns, passing privileges on, and taking them back |

**Past goals (Sprint 2)**

| Sprint 2 goal | Status in Sprint 2 | Status now |
|---|---|---|
| S2-G1 to S2-G7 | Met | Still met, and the Final builds on them: the triggers stop the bad rows in the transactions, and the views are what the server user is allowed to read |
| S2-G8: Kickoff questions 3 and 4 | Not met | Dropped (see above) |

### 2.3 Competency Mapping

**Final submission**

| Competency bullet | Covered by |
|---|---|
| BE L1: Ensures a database never enters an inconsistent state | F-G1: transactions that undo everything when one step fails, and row locks |
| BE: Understands ACID properties and recovery from a crash | F-G1: undo, redo, and undo/redo logs, and the recovery steps |
| BE: Chooses isolation levels and handles transactions that run at the same time | F-G1: conflict-serialisability, SELECT ... FOR UPDATE, and read-only transactions |
| BE: Basic security: gives users only the privileges they need | F-G2: privileges on tables, columns, views, and procedures, and REVOKE |
| DA: Analyses the cost of a query in the External Memory model | F-G3: pages read by a table scan compared with a B+-tree index |
| DA: Uses indexes and query plans to make queries faster | F-G3: EXPLAIN before and after, selections pushed down, and size estimates |
| DA: Writes queries that are correct when the data has NULLs | F-G4: NOT IN vs. NOT EXISTS, COALESCE, and COUNT/AVG with NULLs |
| DM L3: Systematically evaluates strengths and weaknesses of a schema | F-G5: new limitations found while testing the other goals |
---
## 3. Requirements
 
The requirements are grouped into the four parts of the system. For each part, the left column lists what the system must let people do, and the right column lists the data that the database must store in order to support it. Moreover, the ERD in Section 4 shows the entity sets and relationships that those data requirements produced.
 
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
 
The ERD figure shows the multiplicity with arrowheads; however, the (min, max) participation of every relationship is given in the tables below. The values follow the requirements in Section 3 and match `schema.sql`:
- a foreign key that is NOT NULL gives **(1,1)** on that side
- a foreign key that can be NULL gives **(0,1)**
- the other side is **(0,n)**, unless a requirement says "at least one", which gives **(1,n)**

In total, the diagram has **29 entity sets** (16 from the Kickoff and 13 new ones), **35 relationships**, and **2 isa hierarchies**. Due to the fact that the two many-many relationships (*Uses* and *Promotes*) become the mapping relations RecipeLine and CampaignItem, the ERD maps to the **31 relations** in Section 5.
 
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
 
- **Inheritance (isa).** Staff is split into HourlyStaff and SalariedStaff, and CustomerOrder is split into DineInOrder and DeliveryOrder. Each subclass only holds its own attributes; consequently, the 6 attributes that had to be NULL for some rows are gone (G3). Pickup orders have no extra attributes, so they stay as plain CustomerOrder rows.
- **SeatedAt and ServedBy** belong to DineInOrder, due to the fact that only dine-in orders have a table and a server.
- **Weak entity sets.** A role name (Server) is only unique inside one restaurant, an order line number is only unique inside one order, and there is one weather observation per restaurant per day. As a result, Role, OrderItem, and WeatherObservation are identified through their owner.
- **Staff in two roles.** SwapRequest is connected to Staff twice (*Covers* and *DecidesSwap*), and TimeOffRequest is also connected to Staff twice (*Requests* and *DecidesTimeOff*); so, the foreign keys get different names, which are cover_staff_id, staff_id, and decided_by.
- **Derived values are not stored.** Stock levels, order totals, and gross pay are calculated from other data instead of being stored.
- **Kitchen tickets.** An order can be sent to the kitchen in more than one batch; therefore, KitchenTicket is its own entity set, and each order item points to the ticket it is on.
- **Analytics data.** WeatherObservation and Insight store the data that the machine learning features in the backend already use; consequently, the database now matches the backend.
- **No *Posts* relationship.** An announcement is connected to its restaurant through its author (*PostedBy* → Staff → Restaurant). A direct *Posts* relationship would store the same fact twice, and it was a 3NF violation; so, I removed it.
- **Participation that keys cannot enforce.** Contains (an order has at least one item), OnTicket (a ticket has at least one item), and Promotes (a campaign promotes at least one menu item) have a minimum of 1. They are enforced by triggers T5–T6 (Sprint 2, S2-G6), which means that the last item of an order, a kitchen ticket, or a campaign cannot be deleted. However, a new parent row can be empty for a moment before its children are inserted; so, the rule check in `seed.sql` also checks the sample data.
### 4.5 Requirement ↔ ERD Checklist
 
In this checklist, every data requirement in Section 3 is matched to the ERD; additionally, every entity set and relationship is used by at least one requirement.
 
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
- The object-oriented style breaks 13 foreign keys (10 to Staff, 3 to CustomerOrder); as a result, `schema.sql` could no longer stop, for example, a shift for a staff member that does not exist.
- The NULL style is easier to query; however, it brings back the NULL attributes that were removed in Sprint 1 (G3). Moreover, it would need extra CHECKs, for example "exactly one of I (hourly_rate) and J (monthly_salary) is NOT NULL".
- The E/R style keeps every foreign key and has no NULLs. Its only cost is one join when the subclass attributes are needed (Q6, Q13). From my point of view, this cost is small compared with the other two styles.
  
### 4.7 ERD Quality: Batini Criteria (S2-G7)
 
In this part, I rated the ERD on the 8 design criteria from the Improving Conceptual Designs lecture.
 
| Criterion | What it asks | Rating | Evidence |
|---|---|---|---|
| Completeness | Every requirement is in the ERD | Met | Every requirement in Section 3 maps to an entity set or relationship (Section 4.5). All 51 query requirements in Section 8 are written and tested on the schema |
| Correctness | The ER concepts are used correctly: no attribute that should be an entity set, no missing inheritance, no relationship with the wrong number of entity sets, no missing identifier or min/max | Met | Every entity set has an identifier. Inheritance is used for both staff types and order types. Every relationship connects the right entity sets and has a (min, max) (Sections 4.1–4.4). Customer, Role and KitchenTicket are entity sets, not attributes, because they have their own attributes and relationships. `schema.sql` built from the ERD loads, and 62/62 bad statements are rejected (S2-G6) |
| Minimality | Every fact is stored once | Partly met | *Posts* and the `fulfillment` attribute were removed because they repeated other facts (N3), and derived values are not stored. One overlap is left: a dine-in order reaches its restaurant two ways (*Receives*, and *SeatedAt* → DiningTable → *HasTable*). It is kept so that every order has a restaurant, and triggers T3–T4 make sure both paths agree |
| Expressiveness | Requirements are shown naturally | Met | isa for the two kinds of staff and orders, weak entity sets for Role, OrderItem and WeatherObservation, and relationship attributes (`qty_per_serving`, `party_size`) |
| Readability | Drawn on a grid, few line crossings and bends, parents above children | Partly met | The same naming style everywhere, and the tables in 4.1–4.4 split the ERD by module. The full figure has 29 entity sets and many long lines that cross, and the subclasses are not always drawn below their parents |
| Self-explanation | The diagram explains itself without extra text | Partly met | Keys, weak entities, isa and arrowheads are in the figure. The (min, max) values and the CHECK rules (S2-G6) are only in tables and `schema.sql`, not in the figure |
| Extensibility | Easy to change for new requirements | Met | Every module hangs off Restaurant, so a new restaurant needs only new rows. A new kind of order or staff is a new subclass. A new courier or channel needs an ENUM change |
| Normality | The relations fit BCNF, 3NF or 4NF | Met | 29/31 relations in BCNF and 2 in 3NF on purpose (N1, N2), no 4NF violations (Sections 7.3–7.6) |
 
---
 
 
## 5. Relational Schema
 
The ERD in Section 4 maps to **31 relations**, and the table below shows how each ERD construct is mapped.
 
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
 
The table lists the non-trivial functional dependencies of each relation, in the notation X → Y. When several attributes appear on the left side, they determine the right side *together*.
 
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

Every relation in BCNF is also in 3NF. Moreover, all decompositions D1–D8 are dependency preserving, due to the fact that in each one the violating FD goes into R1, where its left side becomes the key, and the original key stays in R2 with everything it determines. Consequently, no FD was lost.
 
**FDs read from the ERD.** Every many-one relationship from E to F gives the FD E's identifier → F's identifier. When a relation holds both E's identifier and F's identifier but is not E itself, this FD can be a hidden BCNF violation. In detail, I checked every relation this way, and I found three FDs that are not in 7.1:
 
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
- **Decision:** I keep OrderItem in 3NF. The redundancy is small, because order_id is repeated once per line and it is already part of the key; moreover, the key stays enforceable with a PRIMARY KEY.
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
- **Decision:** I keep TimeClockEvent in 3NF, because unscheduled clock-ins are a real case in the restaurant.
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

**Summary:** 29 relations are in BCNF, and 2 relations (OrderItem, TimeClockEvent) are in 3NF on purpose. As a result, all 31 relations are at least in 3NF.
 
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
- Consequently, the correct model is an FD, not an MVD: each order line points to its ticket, order_id, line_no → ticket_id (*OnTicket*). This is the reason why KitchenTicket is its own entity set instead of a list inside the order.

**4NF check:** apart from the case avoided in M1, no relation in Section 5 stores two independent multi-valued facts about the same key; so, there are no non-trivial MVDs. Therefore, every relation in BCNF is also in 4NF.
 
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

This FD is easy to miss, because E, F, G → H cannot be used directly in R2 since E is gone; however, projecting finds it through C, D → E.
 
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
 
Each query requirement is written as a sentence and linked to the feature in Section 3 that needs it. In order to turn a requirement into a query, I follow the What / Where / How steps from the lectures: **what** the output should show (SELECT / π), **where** the data comes from (FROM / JOIN / ⋈), and **how** the rows are chosen and grouped (WHERE / HAVING / σ, GROUP BY / γ). Moreover, the last column names the technique from the lectures that the query needs.
 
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
 
Every constraint is written as a query that must return no rows (= ∅), and t1 ≠ t2 means that the two rows differ in at least one attribute.
 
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

In `transactions.sql`, there are 8 procedures, and in each one, the writes that belong together run as one transaction:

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

MySQL does not undo the earlier statements of a transaction by itself when one statement fails; so, each procedure has an error handler that runs ROLLBACK.

**Result (`transactions_output.txt`):** every good run commits, and every bad run rolls back. 

#### Logging the place-an-order transaction

Transaction T is P1 with good data, and it writes 3 elements:
- O = CustomerOrder (906, restaurant 1, IN_PERSON, PENDING, 2026-11-08 13:00)
- L1 = OrderItem (906, line 1, Burger, 2, 18.00)
- L2 = OrderItem (906, line 2, Cheesecake, 1, 9.00)

Before T, none of these rows exist; so, their old value is "none".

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
- **Undo/redo log (rule UR1):** the old and the new value go to the log before the row goes to disk; however, <COMMIT T> can come before or after the rows.

#### Recovery after a crash at 3 points

| Crash point | Undo log | Redo log | Undo/redo log |
|---|---|---|---|
| **1. Before <COMMIT T> is on disk** | T is not committed. Read the log backwards and set L2, L1, O back to "none" (delete any of them that reached disk), then write <ABORT T> | T is not committed, so do nothing. By rule R1, none of its rows reached disk | T is not committed, so undo it (latest first) |
| **2. <COMMIT T> is on disk, but not all rows are** | Cannot happen: rule U2 writes <COMMIT T> only after all rows are on disk | T is committed, so redo it: write O, L1, L2 from the log (earliest first) | T is committed, so redo it |
| **3. Everything is on disk** | T is committed, so there is nothing to undo | T is committed; redo writes the same values again, which is safe | Redo writes the same values again, which is safe |


#### Isolation

Some transactions first **check** something and then **write** based on what they saw. If two of them run at the same time, both of them can pass the check before either one writes. In my database, there are two cases like this:

- **Two hosts book table 2 for overlapping times.** X = the bookings of table 2 within 2 hours of the new booking.
- **Two cooks use the last cod.** X = the cod stock (0.20 kg left; one Fish and Chips needs 0.20 kg).

Both of them have the same schedule:

R1(X) R2(X) W1(X) W2(X)

- The conflicts are R1(X)–W2(X), R2(X)–W1(X), and W1(X)–W2(X), because they use the same element and at least one of them is a write.
- In order to make it serial as T1 then T2, R2(X) would have to move after W1(X); however, they are a conflict, so they cannot be swapped.
- In order to make it serial as T2 then T1, R1(X) would have to move after W2(X); however, they are also a conflict.
- As a result, the schedule is **not conflict-serialisable**: both hosts book the table, or both cooks take the cod and the stock goes below 0.

**The fix.** Both procedures lock the parent row before they check:
- **P8 `book_table`** runs `SELECT ... FROM DiningTable WHERE table_id = ? FOR UPDATE` first. A second host who books the same table has to wait until the first one commits; then, the check sees the new booking.
- **P6 `cook_order`** runs `SELECT ... FROM InventoryItem WHERE inventory_item_id IN (the order's ingredients) FOR UPDATE` first. A second cook has to wait; then, the cook sees the stock that the first cook already took out.

With the lock, the schedule becomes L1 R1(X) W1(X) COMMIT1, then L2 R2(X), which is serial (T1 then T2). SERIALIZABLE would also stop both problems; however, both transactions would read with shared locks and then both would try to write, so MySQL would cancel one of them as a deadlock, and the application would have to retry it.


| Transactions | Level | Why |
|---|---|---|
| Dashboard queries and views (Q1–Q51, V1–V4) | READ ONLY (`view_query.sql`) | They never write. Read-only transactions cannot have a conflict, so they are always conflict-serialisable. A write inside one fails ("Cannot execute statement in a READ ONLY transaction", `view_output.txt`) |
| P1 `place_order`, P3 `start_campaign` | REPEATABLE READ (default) | They only insert new rows; keys, foreign keys, and triggers check the rest |
| P2 `fire_ticket`, P7 `finish_order` | REPEATABLE READ (default) | UPDATE locks the rows it changes, and the check is done inside the same transaction |
| P6 `cook_order`, P8 `book_table` | REPEATABLE READ + `SELECT ... FOR UPDATE` on the parent row | Check-then-write: the lock makes them run one after another for the same ingredient or table |
| P4 `approve_swap`, P5 `approve_time_off` | REPEATABLE READ (default) | Also check-then-write, but not locked yet |

### 8.5 User Authorisation (F-G2)

In this part, I made three MySQL users, one for each type of staff, and each one gets only the privileges that they need. The privileges are passed down as root → owner → manager → server (`Authorisation/`).

| User | Gets privileges from | What they can do | What they cannot do |
|---|---|---|---|
| owner_user | root | ALL PRIVILEGES on the restaurant database, WITH GRANT OPTION | (nothing denied in this database) |
| manager_user | owner | SELECT on every table (WITH GRANT OPTION); INSERT/UPDATE on Shift, SwapRequest, TimeOffRequest, StaffingRequirement, MenuItem; INSERT on StockMovement; INSERT on Reservation and EXECUTE on `place_order` (both WITH GRANT OPTION); SELECT, UPDATE on the HarbourOrders view (WITH GRANT OPTION) | Delete staff, change pay records, drop tables |
| server_user | manager | SELECT on only 4 columns of Staff (staff_id, restaurant_id, name, role_name) and 2 columns of Customer (customer_id, name); SELECT on MenuItem, MenuCategory, DiningTable, and the views OpenOrders and EmployeeSchedule; SELECT/INSERT on Reservation; EXECUTE on `place_order`; SELECT, UPDATE on the HarbourOrders view | See staff phone or email, see pay records, change prices, add order lines directly, delete orders, give privileges to anyone, update CustomerOrder directly, move an order to another restaurant |


#### Write through a privileged view

The server should be able to change the tip of an order; however, it should not be able to change orders of the other restaurant or move an order to another restaurant. Due to the fact that GRANT cannot choose rows, I made the view HarbourOrders, which shows only the orders of Harbour Grill and has WITH CHECK OPTION. The server gets UPDATE on the view, but not on CustomerOrder.

- Updating a Harbour Grill order through the view works.
- Updating a Kebab Corner order through the view changes 0 rows, because the view cannot see it.
- Moving an order to restaurant 2 through the view fails (error 1369), because the row would leave the view.
- Updating CustomerOrder directly fails (error 1142), because the server has no privilege on the table itself.

#### Grant diagram

As in the lecture, ** means the owner of the privilege and * means WITH GRANT OPTION.

Before the REVOKE:

```
Root: ALL **  ──►  Owner: ALL *
Owner: ALL *  ──►  Manager: SELECT * (all tables)
Owner: ALL *  ──►  Manager: INSERT on Reservation *        ──►  Server: INSERT on Reservation
Owner: ALL *  ──►  Manager: EXECUTE on place_order *       ──►  Server: EXECUTE on place_order
Owner: ALL *  ──►  Manager: SELECT, UPDATE on HarbourOrders * ──►  Server: SELECT, UPDATE on HarbourOrders
```

Then, the owner revokes the INSERT on Reservation and the EXECUTE on `place_order` from the manager.

- **In the lecture:** the two Manager nodes are deleted. Then, the two Server nodes cannot be reached from a ** node anymore; so, `REVOKE ... CASCADE` deletes them too.
- **In MySQL:** `REVOKE ... CASCADE` is a syntax error, because MySQL has no CASCADE or RESTRICT for REVOKE. Only the Manager nodes are deleted, and the Server nodes **stay**; after the REVOKE, the server can still take a booking and still run `place_order` (`security_after_revoke.sql`).

After the REVOKE:

```
Root: ALL **  ──►  Owner: ALL *
Owner: ALL *  ──►  Manager: SELECT * (all tables)
Owner: ALL *  ──►  Manager: SELECT, UPDATE on HarbourOrders * ──►  Server: SELECT, UPDATE on HarbourOrders
(no grantor)  ──►  Server: INSERT on Reservation, EXECUTE on place_order
```

Consequently, in MySQL, taking privileges back from a person does **not** take back what they already gave away; so, the owner has to revoke them from the server too.

**Result (`security_output.txt`):** every allowed statement works, every statement that should be denied fails, and the `REVOKE ... CASCADE` line is a syntax error; so, there are 13 errors in total.



### 8.6 Indexes and Query Plans (F-G3)

`Index/big_data.sql` adds 20,000 orders (2 items each, 29 orders a day over 689 days) and 6,300 shifts; so, the tables are big enough for indexes to matter. Moreover, a newer order always has a bigger order_id, as in the real application. Then, `Index/index_test.sql` runs EXPLAIN on 5 queries before and after adding 3 B+-tree indexes (`Index/index_output.txt`).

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


#### I/O cost (External Memory model)

One page read is 1 I/O. A secondary index entry is about 25 bytes; so, one 16 KB page holds about 650 entries, and the 20,027 entries fit in about 31 leaf pages under one root, which gives **height 2**. Moreover, the table itself is stored in its primary key B+-tree (clustered by order_id), which also has height 2.

| Query | Table scan | With the index | Why |
|---|---|---|---|
| I1 (912 rows) | 97 | about 2 + 2 + 2 + 5 = **11** | 2 to go down the index, 2 leaf pages, 2 to go down the table, 5 pages of rows (912 / 206). The rows are next to each other because newer orders have bigger order_ids |
| I2 (111 rows) | 97 (or more with the foreign key index) | about 2 + 1 + 2 + 2 = **7** | The orders of both restaurants are mixed, so 111 orders of restaurant 1 sit on about 2 pages |
| I3 (453 rows) | 97 | about 2 + 1 = **3** | Covering index: no table pages at all |
| I4 with DATE() | 97 | about 2 + 31 = **33** | Every leaf page of the index is read |
| I4 as a range | 97 | about 2 + 1 = **3** | Covering index, 32 rows on 1 leaf page |
| I5 (70 rows) | 18 | about 2 + 1 + 2 + 1 = **6** | 70 shifts sit on 1 page (350 rows per page) |

#### Logical and physical query plans

In order to keep the plans short, I use letters, as I did in the BCNF decompositions.

| Letter | R | S | M |
|---|---|---|---|
| Relation | CustomerOrder | OrderItem | MenuItem |

| Letter | A | B | C | D |
|---|---|---|---|---|
| Attribute | order_id | restaurant_id | created_at | menu_item_id |

- **Statistics:**
  - T(R) = 20,027, V(R, A) = 20,027, V(R, B) = 2
  - T(S) = 40,050, V(S, A) = 20,027, V(S, D) = 12
  - T(M) = 12, V(M, D) = 12
- **Rules from the lecture:**
  - σ[B = b](R) → T(R) / V(R, B)
  - σ[C in d days](R) → T(R) · d / 689 (I assume that the orders are spread evenly over the 689 days)
  - R ⋈ S on A → T(R) · T(S) / max(V(R, A), V(S, A))

##### P1: Q32 (restaurant 1, last 7 days)

- **Plan A (as written in SQL):** σ[B = 1 ∧ C in 7 days](R ⋈ S)
  - R ⋈ S → 20,027 · 40,050 / max(20,027, 20,027) = 40,050 (real: 40,050)
  - σ[B = 1] → 40,050 / 2 = 20,025
  - σ[C in 7 days] → 20,025 · 7 / 689 = 203 (real: 218)
  - Sum of the in-between results = 40,050 + 20,025 + 203 = **60,278**
- **Plan B (selections pushed down):** σ[B = 1 ∧ C in 7 days](R) ⋈ S
  - σ[B = 1](R) → 20,027 / 2 = 10,014 (real: 10,023)
  - σ[C in 7 days] → 10,014 · 7 / 689 = 102 (real: 111)
  - ⋈ S → 102 · 40,050 / 20,027 = 204 (real: 218)
  - Sum = 10,014 + 102 + 204 = **10,320**
- **Result:** Plan B is about 6 times smaller. 

##### P2: Q25 (best-selling items of restaurant 1, last 30 days)

- **Plan A:** σ[B = 1 ∧ C in 30 days]((R ⋈ S) ⋈ M)
  - R ⋈ S → 40,050 (real: 40,050)
  - ⋈ M on D → 40,050 · 12 / max(12, 12) = 40,050 (real: 40,050)
  - σ[B = 1 ∧ C in 30 days] → 40,050 / 2 · 30 / 689 = 872
  - Sum = 40,050 + 40,050 + 872 = **80,972**
- **Plan B:** (σ[B = 1 ∧ C in 30 days](R) ⋈ S) ⋈ M
  - σ[B = 1 ∧ C in 30 days](R) → 20,027 / 2 · 30 / 689 = 436 (real: 453)
  - ⋈ S → 436 · 40,050 / 20,027 = 872 (real: 906)
  - ⋈ M on D → 872 · 12 / max(12, 12) = 872 (real: 902)
  - Sum = 436 + 872 + 872 = **2,180**
- **Result:** Plan B is about 37 times smaller.

##### P3: Q51 (last month's revenue of every restaurant, 31 days)

- **Plan A:** σ[C in 31 days](R ⋈ S)
  - R ⋈ S → 40,050 (real: 40,050)
  - σ[C in 31 days] → 40,050 · 31 / 689 = 1,802
  - Sum = 40,050 + 1,802 = **41,852**
- **Plan B:** σ[C in 31 days](R) ⋈ S
  - σ[C in 31 days](R) → 20,027 · 31 / 689 = 901 (real: 912)
  - ⋈ S → 901 · 40,050 / 20,027 = 1,802 (real: 1,823)
  - Sum = 901 + 1,802 = **2,703**
- **Result:** Plan B is about 15 times smaller.

In all three queries, pushing the selections down below the join makes the in-between results 6 to 37 times smaller. Moreover, the estimates are within 10% of the real counts, due to the fact that the test data is really spread evenly over the dates. However, with real data (busier weekends, or a busier restaurant), the estimates would be less exact; so, a histogram would help.

### 8.7 NULL Tests (F-G4)

`NULL/null_tests.sql` adds one row with a NULL for each test, and it runs the query before and after. Everything is inside one transaction, which is rolled back at the end; so, the sample data does not change (`NULL/null_tests_output.txt`).

**NOT IN.** NOT IN returns no rows at all if the subquery returns a NULL, because `x NOT IN (…, NULL)` is never TRUE.

| Test | Query | NULL row added | Before → after | Fix |
|---|---|---|---|---|
| N1 | "tickets with no items" | an empty ticket | NOT IN: 0 (wrong) | NOT EXISTS: 1 |
| N2 | Q29 tables by section | a table with no section | 3 groups → a 4th group called NULL | `COALESCE(section, 'No section')` |
| N3 | Q33 average tip by payment type | a fulfilled order with no payment type | 4 groups → a 5th group called NULL | `COALESCE(payment_type, 'NOT RECORDED')` |
| N4 | Q34 average prep time by channel | a finished order with no start time | PHONE 4 → 5 orders, but the average stays 20.5: COUNT counts the order, AVG skips its NULL time | `AND started_at IS NOT NULL`: back to 4 orders |
| N5 | Q20 waste cost | 5 wasted patties with no unit cost | Beef Patty stays 12.00: SUM skips the NULL, so the waste is hidden | adds `COUNT(*) - COUNT(unit_cost) AS rows_without_cost` = 1 |
| N6 | Q24 dish margin | a new ingredient in the Burger with no known cost | margin stays 13.01, as if the ingredient were free | if any ingredient has no cost, the margin is NULL (unknown) |
| N7 | Q8 hours worked | Ben clocks in and out with no shift (shift_id is NULL) | Ben stays 8.05 hours: NULL = NULL is not TRUE in a join, so his 4 extra hours are lost | not fixed: Q8 would need to pair the clock-in and clock-out by staff member and time instead of by shift |

### 8.8 Changing Data with Subqueries (Sprint 2 feedback)

`modify.sql` changes the data with INSERT, UPDATE, and DELETE statements that need a subquery to decide which rows to change. Everything runs in one transaction, which is rolled back at the end; so, the sample data does not change (`modify_output.txt`).

| Test | Statement | Condition | Before → after |
|---|---|---|---|
| M1 | INSERT … SELECT: copy next week's shifts one week ahead | NOT EXISTS an approved time-off request in the new week | 0 → 5 shifts; Ben's 2 shifts are not copied, because he has approved time off on Nov 20–21 |
| M2 | UPDATE MenuItem: hide a dish | IN a subquery that joins RecipeLine with the KitchenStock view, and keeps the ingredients with fewer than 2 servings left | Fish and Chips (cod) and Brownie (chocolate) are hidden; Burger stays available |
| M3 | DELETE Reservation: remove the no-shows of repeat no-show customers | IN a subquery with GROUP BY and HAVING COUNT(*) >= 2 on the same table | 2 → 0 no-shows |

**MySQL error 1093.** The first version of M3 reads Reservation in its subquery while it deletes from Reservation, and MySQL does not allow this ("You can't specify target table for update in FROM clause"). The fixed version puts the subquery inside another subquery in FROM (`repeat_no_shows`); so, MySQL calculates the list of customers first and saves it as a temporary table, and then it deletes. As a result, the file has 1 expected error.

---

## 9. Implementation

I ran all the files on MySQL 8.4 in Command Prompt, from the main folder. However, some files change the data; so, they must run in this order:


| File |
|---|
| `schema.sql` |
| `seed.sql` |
| `staff_query.sql`, `menu_query.sql`, `foh_query.sql`, `marketing_query.sql` |
| `view_query.sql` |
| `null_check.sql` |
| `NULL/null_tests.sql` |
| `modify.sql` |
| `transactions.sql` |
| `Authorisation/security_*.sql` (6 files: setup, owner, manager, server, revoke, after_revoke) |
| `schema.sql` and `seed.sql` again, so the index tests start from the sample data |
| `Index/big_data.sql` |
| `Index/index_test.sql` |

---

## 10. Known Limitations

1. **Cross-restaurant consistency.** Every row belongs to one restaurant; so, the data of each restaurant stays separate. I compared two options: adding restaurant_id to the connecting tables breaks BCNF; therefore, the tables stay in BCNF, and the rule is enforced by **triggers T1–T4** (Sprint 2). In detail, an order line must use a menu item of the order's restaurant, and a dine-in order must use a table and a server of the order's restaurant. However, other connections (for example, the table and the customer of a reservation, or the staff member of a shift and a staffing requirement) are still only checked by the application, which always filters by the logged-in restaurant.

2. **"At least one" rules for new rows.** Triggers T5–T6 stop the last item of an order, a kitchen ticket, or a campaign from being deleted. However, they cannot stop a new order, ticket, or campaign from being empty for a moment, due to the fact that the parent row is inserted before its children. In order to fix this, the place-order, fire-ticket, and start-campaign procedures save the parent and its children in one transaction (Section 8.4); so, they never leave an empty parent. Only a user who inserts into CustomerOrder directly can still make an empty order; therefore, the server user can only add orders through the procedure (Section 8.5).

3. **Privileges are per type of user, not per restaurant (Front of House).** The server user can read the OpenOrders view; however, the view shows the open orders of **both** restaurants (Section 8.5), because GRANT cannot choose rows by itself. The HarbourOrders view shows that a view can choose the rows; however, it needs one view for each restaurant. **Fix:** one MySQL user per staff member and a table that maps each user to a restaurant, and then views that filter with `CURRENT_USER()`; until then, the application filters by restaurant.

4. **The OwnerSales view cannot use the date index (Marketing and Analytics).** The owner dashboard filters the view by `day`, which is `DATE(created_at)`. This is the same problem as I4 in Section 8.6: an index on created_at cannot be used through DATE(); so, on 20,000 orders, the view reads every order. **Fix:** for date filters, query CustomerOrder with a range on created_at (as in I4), or add a day column.

---

## 11. Use of Generative AI and Prior Work

**Prior work.** I wrote the original Prisma schema and application organically during an entrepreneurship co-op term, before this course. Everything in this document and repository is a redesign that I did for CSC 370. In addition, `schema.sql` was partly implemented in my co-op work term; I only converted the Prisma ORM tables to SQL, and I did not focus on NULL values at first; so, NOT NULL / NULL were added in Sprint 1.

**Generative AI.**

- **Claude (Anthropic)** was used to review the original schema for unseen relations and to draft this document (wording, structure ideas, and confirming the logic). Additionally, I asked AI how to meet the course rubric better in order to reach an A+, and the BCNF Verification is generated by AI. Moreover, I used AI as a guide to do the assignment step by step in the most meaningful and the fastest way; so, I used it for planning; however, I did not follow it blindly, and I did other things before what I should do according to AI. Even though I mapped the competencies to what I did, I also got help from AI to match them in a better way, and I actually understood what I did in a level-wise category. In Sprint 2, I first wrote my own version of the SQL code and relational algebra; however, because it was complicated and I had to verify it, I used Claude to be sure. Also, `seed.sql` is fully AI generated, as I believe this was not a requirement of the class/project. I also used AI to make more query requirements; however, I then removed 22 of them, because they were unnecessary in terms of the business scope.
- **Final submission.** I used Claude to draft the stored procedures in `transactions.sql`, the authorisation files, `big_data.sql`, `index_test.sql`, `null_tests.sql`, and `modify.sql`, and the log tables, I/O estimates, and size estimates in this document. I chose the goals from the new lectures, I decided which ones to drop or merge, and I decided what each user is allowed to do. Then, I checked everything by running it myself on MySQL 8.4. Where MySQL behaved differently from the lecture, I wrote down what MySQL really did.

**How I verified the work.** Due to the fact that I worked through the functional dependencies and decompositions myself, using AI did not replace developing the course competencies. However, I still believe that there might be problems in them, especially after implementing all the data entities; so, I will need to confirm them with the TA. Additionally, because it is my own idea, technically there is no right or wrong way to do it explicitly; I might need to reestablish the relationships based on what we are going to implement as a functionality in the project. In Sprint 2 and in the Final submission, I studied the logic and the keywords, which were also beyond the class scope. Consequently, I believe that I learned more than what is required in the class.

---

## 12. References

- Chester, S. (2026). *CSC 370 lecture slides:* Storing Data with SQL; Retrieving Data with SQL; Conceptual Design; Multiplicity; FDs and Keys; BCNF Decomposition; Constraints in Relational Algebra; Weak Entity Sets & Inheritance; Improving Conceptual Designs; ERDs to FDs; Projecting FDs; Third Normal Form; 4NF & Multivalued Dependencies; SELECT-FROM-WHERE; Grouping and Aggregation; Subqueries 1 and 2; ACID Properties; Transactions & Atomicity; Logging & Durability; Isolation Levels; User Authorisation; The External Memory Model; B+-Tree Indexes; Logical Query Plans; Physical Query Plans. University of Victoria.


**Videos**
- making IT simple. (4 years ago - current year 2026). *Functional Dependency in DBMS* [Video]. YouTube. https://youtu.be/fZ41WtisQgo
- making IT simple. (5 years ago - current year 2026). *Normalization in DBMS | Insertion, Updation & Deletion Anomalies* [Video]. YouTube. https://youtu.be/UF0UHCX-z0E
- Decomplexify. (4 years ago - current year 2026). *Learn Database Normalization - 1NF, 2NF, 3NF, 4NF, 5NF* [Video]. YouTube. https://youtu.be/GFQaEYEc8_8
- Decomplexify. (4 years ago - current year 2026). *Learn Boyce-Codd Normal Form (BCNF)* [Video]. YouTube. https://youtu.be/VWnKUKH4tLg
