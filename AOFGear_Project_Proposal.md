# AOFGear – Initial Database Project Proposal

**Student:** Jonathan Nagle  
**Course:** CSC240 – Database Design  
**Project:** AOFGear – Custom Apparel Order Management System

## Application Overview

For my database project, I plan to design a database for **AOFGear**, a custom apparel business that produces personalized clothing and merchandise for individuals, sports teams, and organizations. Products include T-shirts, hoodies, hats, and other apparel that customers can customize with logos, names, numbers, and designs.

The database will support an order management application that keeps customer information, product options, orders, inventory, payments, and production progress in one place. Instead of relying on separate spreadsheets and manual tracking, AOFGear will be able to follow an order from the initial customer request through production and pickup or delivery.

## Planned Entities

The database will likely include the following entities, which may become tables as the project develops:

- **Customers:** Contact information for people and organizations placing orders.
- **Products:** Types of apparel and merchandise offered, including descriptions and base prices.
- **Product Variants:** Available sizes, colors, and other options for each product.
- **Designs:** Artwork, logos, and graphics that can be applied to products.
- **Orders:** Order dates, customers, overall status, and order totals.
- **Order Items:** The specific products, quantities, sizes, colors, and customizations included in each order.
- **Inventory:** Available quantities of blank apparel and other materials.
- **Payments:** Amounts, payment dates, payment methods, and payment status for orders.
- **Production Tasks:** Work required to complete an order, such as printing, pressing, quality checks, and packaging.

These entities will connect related information, such as a customer having multiple orders and an order containing multiple customized products.

## Business Processes Supported

The database will support several common business activities:

1. **Create and manage customer records.** Add new customers, update contact information, and view previous orders.
2. **Browse and customize products.** Choose a product, size, color, quantity, and optional personalized designs, names, or numbers.
3. **Place and track orders.** Create orders with one or more items and update their status as work progresses.
4. **Manage inventory.** Track blank apparel by product, size, and color and identify stock needed to fulfill orders.
5. **Record payments.** Track payment amounts and whether an order is unpaid, partially paid, or fully paid.
6. **Manage production.** Track orders through stages such as awaiting materials, preparing designs, printing or pressing, and ready for pickup or delivery.
7. **Review business activity.** Look up customer order history, outstanding orders, popular products, and inventory levels.

## Project Goals

The main goal is to design an organized, reliable database that helps a small custom apparel business manage orders accurately and efficiently. The database should reduce mistakes involving sizes, colors, and personalization, make it easier to see which orders still need work, and provide useful information about inventory and sales.

This initial proposal describes the planned application and its major data needs. The exact entities and relationships may change as the database design is developed during the course.
