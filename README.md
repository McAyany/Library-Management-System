# Library Management System

## Overview
This project is part week 8 PLP assignment.
It implements a **relational Database Management System (DBMS)** for a Library Management System using **MySQL**.
The goal is to design, structure, and enforce constraints for managing books, members, staff, loans, reservations, and fines within a library.
---
## Objectives
-Design and implement a **normalized relational database schema**
-Define **relationships** (one-to-one, one-to-many, many-to-many).
-Apply **constraints** (PRIMARY KEY, FOREIGN KEY, UNIQUE, NOT NULL).
-Provide **supporting features** such as stored procedures, views, and indexes.
-Demonstrates how the database can be used in real-world library operations.
---
## Database Schema
### Main Entities:
- **Authors** -stores author information.
- **Publishers** - details of book publishers.
- **Categories** - classification of books.
- **Books** -logical book records (linked to authors,publishers, and categories).
- **Book Copies** - physical copies of each book.
- **Members** - library patrons.
- **Staff** librarians and administrators.
- **Loans** - records of books borrowed and returned.
- **Reservations** - book reservations by members.
- **Fines** -overdue/lost fines linked to loans.
- **Tags** - optional keyword tags for books.

### Relationships:
- A book can have **multiple authors** (many-to-many).
- A publisher can publish **many books** (one-to-many).
- A book belongs to **one category** (one-to-many).
- A member can borrow **many copies** (one-to-many).
- Loans link **members, staff, and book copies**.
- Reservations link **members and books**.
---
## Deliverables
The main deliverables is:
- 'library_management.sql'
    Contains:
    -'CREATE DATABASE' statement
    - 'CREATE TABLE' statements
    -  Relationaship constraints (PRIMARY & FOREIGN KEYS)
    -  Indexes
    -  Example **View**: 'vw_current_loans
    -  Example **Stored Procedure**: 'sp_return_book'
 
---
## How to Use
1. **Setup Database**
   ```bash
   mysql -u root -p < library_management.sql

2. **Switch Database**
   ```sql
   USE library_management;

3. **View Schema**
   ```sql
   SHOW TABLES;

4. **Run Sample Query**
   ```sql
   SELECT * FROM vw_current_loans;

5. **Test Stored Procedure**
   ```sql
   CALL sp_return_book(1, NOW());
 
## Constraints & Business Rules

- **Unique Constraints** on ISBN, accession numbers, membership numbers, and employee numbers.

- **Foreign Keys** ensure referential integrity across books, authors, publishers, members, and staff.

- **NOT NULL ensures** critical fields are always filled.

- **ENUM fields** restrict values (e.g., loan status, book copy status).

-**Stored Procedure** enforces fine calculation rules.

## Example ERD (Conceptual)

- Books ↔ Authors → Many-to-Many

- Books ↔ Categories → Many-to-One

- Books ↔ Publishers → Many-to-One

- Books ↔ Copies → One-to-Many

- Members ↔ Loans → One-to-Many

- Loans ↔ Fines → One-to-One

- Members ↔ Reservations ↔ Books → Many-to-Many


## Notes

- This schema is extensible (branches, inter-library loans, audit logs can be added).

- Sample data can be inserted for testing (INSERT statements not included in this version).

## Author

Assignment created by **Zacharia Obala**
Course: Database Management Systems
Date:  24 September 2025
