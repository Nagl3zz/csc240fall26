# AOF Gear – Custom Apparel Order Management System

**Student:** Jonathan Nagle  
**Course:** CSC240-200 – Database Programming  

## Project overview

For my final database project, I chose to work on something related to my own custom apparel business, AOF Gear. The business makes personalized apparel and merchandise for individuals, teams and organizations. An order might include several different shirt sizes, hoodies with individual names, or apparel with custom graphics.

One of the challenges with these orders is keeping the product information, personalization requests, inventory, payments and production status organized. The purpose of this database is to keep that information together so that it is easier to see what a customer ordered, what still needs to be made, and how much is still owed.

This project focuses on the database itself rather than a complete online ordering application.

## Changes from my original proposal

My initial proposal outlined a larger order management system. The final project still addresses the main goals of the proposal, but I narrowed the scope to focus on the information needed to manage and report on orders.

| Original proposal | Final project |
| --- | --- |
| Separate artwork and designs table | Customization instructions are stored on individual order lines. |
| Separate inventory table | Available stock is stored with each product variant, since inventory depends on size and color. |
| Individual production tasks for printing, pressing and packaging | Orders have an overall production status. A status history table records changes, and a view shows work still in production or pending. |
| Order totals and payment status stored with orders | Totals and remaining balances are calculated from order items and recorded payments using functions and a view. |
| Tracking orders through pickup or delivery | The final database tracks orders through Pending, In Production, Ready and Completed. Separate delivery and pickup records are outside the current scope. |

These changes keep the database manageable for this course. A future version could include reusable artwork, separate production tasks and more detailed inventory and fulfillment records.

## Database design

The final database contains seven tables.

| Table | Primary key | Purpose |
| --- | --- | --- |
| customers | customer_id | Stores customer names, organizations and email addresses. |
| products | product_id | Stores the product name and category. |
| product_variants | variant_id | Stores a product's size, color, current price and available stock. |
| orders | order_id | Stores the customer, order date and production status. |
| order_items | item_id | Stores the items ordered, quantities, original selling prices and customization details. |
| payments | payment_id | Records payment amounts, dates and methods. |
| status_history | history_id | Tracks changes to order status. |

### Table relationships

- One customer can have multiple orders.
- One product can have multiple product variants.
- One order can have multiple order items.
- One product variant can appear on multiple order items.
- One order can have multiple payments and multiple status history records.

The order_items table connects orders and product variants, allowing one order to include different products and one product variant to appear in different orders.

The design follows third-normal-form principles for the main entities by separating customer, product and transaction information. For instance, a customer name does not have to be stored again every time an order is placed. The unit price is recorded on the order item so that a later price change does not change the original order total.

### Data integrity

The tables use primary keys to identify records and foreign keys to enforce relationships. CHECK constraints prevent negative prices or inventory and nonpositive order quantities or payments. The combination of product ID, size and color must be unique in the product_variants table.

Monetary values use DECIMAL rather than floating-point data types. Order statuses and payment methods use ENUM fields to limit the values that can be entered.

## Stored procedures

| Procedure | Purpose |
| --- | --- |
| create_order | Creates a customer order and returns the new order ID using an OUT parameter and LAST_INSERT_ID(). |
| add_order_item | Looks up the current product variant price and adds an item with its quantity and customization instructions. |
| update_order_status | Validates the requested status and changes an existing order. |

The SQL script includes CALL statements that demonstrate each stored procedure. For example, the fourth sample order is created using create_order, then an item is added to it and its status is updated.

## Functions

| Function | Purpose |
| --- | --- |
| order_total | Calculates the total value of the items on an order. |
| order_balance | Subtracts recorded payments from the order total. |

For example:

```sql
SELECT order_total(1) AS total,
       order_balance(1) AS balance;
```

The expected result for order 1 is a total of $340 and an outstanding balance of $190.

## Views

| View | Purpose |
| --- | --- |
| order_summary | Displays orders, customer information, total prices, payments received and balances. |
| production_queue | Displays products and customization instructions for pending and in-production orders. |
| low_stock | Shows product variants with ten or fewer units available. |

The order_summary view totals payments and order items separately before joining them. This prevents double counting when an order has more than one item and more than one payment.

## Triggers

- **reserve_stock:** Reduces the available inventory when an order item is added. It rejects an order line if there is not enough inventory.
- **prevent_line_update:** Prevents changes to existing order lines in this database.
- **prevent_line_delete:** Prevents removal of existing order lines so inventory reservations remain consistent.
- **log_status:** Records the old and new statuses whenever an order's status changes.

## Sample data

I used familiar Boston and New England athletes for the sample customers. The orders, prices, payments and email addresses are fictional and are not actual business transactions. Team associations may be historical.

| Customer | Team association |
| --- | --- |
| Jayson Tatum | Boston Celtics |
| David Pastrnak | Boston Bruins |
| David Ortiz | Boston Red Sox |
| Tom Brady | New England Patriots |

The sample records include shirts, hoodies, rhinestone tanks and DTF transfers in a variety of sizes and colors. Some orders are paid in full, some are partially paid, and others have not been paid.

## Running the database

The complete schema, sample data, database objects and example statements are included in [AOF_Gear.sql](AOF_Gear.sql).

1. Connect to a MySQL server using a SQL client that supports DELIMITER statements.
2. Open AOF_Gear.sql.
3. Execute the entire script.
4. Review the query results at the end of the script.

The script drops and recreates the dedicated aof_gear_demo database. Do not run it if that database contains information you need to keep. The MySQL account must have the privileges required to create databases, tables, stored routines, views and triggers.

Additional SELECT statements in the script demonstrate joins, aggregate functions, GROUP BY, HAVING and a correlated EXISTS subquery.

To review the database after running the full script:

```sql
USE aof_gear_demo;

SELECT * FROM customers;
SELECT * FROM order_summary ORDER BY order_id;
SELECT * FROM production_queue;
SELECT * FROM low_stock;
SELECT * FROM status_history;
```

## Expected results

After running the complete script on a fresh database, the order summary should contain the following records:

| Customer | Order total | Paid | Balance | Status |
| --- | ---: | ---: | ---: | --- |
| Jayson Tatum | $340 | $150 | $190 | In Production |
| David Pastrnak | $300 | $300 | $0 | Completed |
| David Ortiz | $10 | $0 | $10 | Pending |
| Tom Brady | $30 | $0 | $30 | In Production |
| **Total** | **$680** | **$450** | **$230** | |

The sample data contains four orders, five order lines, 34 units ordered, three payments and three status changes. The Adult M black shirt inventory should decrease from 25 units to 23 after the demonstration order is created.

These are the expected results calculated from the sample data. The SQL has been reviewed for consistency; successful execution still needs to be confirmed on a live MySQL server.

## Limitations and future improvements

This project is a database prototype, not a complete production ordering or accounting system. It tracks recorded payments but does not process them. Taxes, shipping costs, discounts, refunds, cancellation, restocking and user authentication are outside the scope.

Order lines cannot be edited or deleted in this version because the inventory reservation would also need to be adjusted. Overpayments can result in negative balances. The stored procedure checks that the order status is valid, but does not enforce a particular sequence of status changes.

If I continue developing this project, I would like to add separate artwork records, more detailed production tasks, order adjustments and a customer-facing ordering application. Although i most likely will not continue development as I just launched a new website. 

## Conclusion

This project gave me a way to apply the database concepts from CSC240 to the work involved in managing custom apparel orders. Using related tables, stored procedures, functions, views and triggers allows customer orders, inventory, payments and production information to be kept together and reported on without manually calculating every order.
