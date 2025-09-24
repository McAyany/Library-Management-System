
/*
Library Management System SQL schema
Author: ChatGPT
Date: 2025-09-23
This file creates the database and tables with constraints for a Library Management System.
*/

DROP DATABASE IF EXISTS `library_management`;
CREATE DATABASE `library_management` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `library_management`;

-- Table: authors
CREATE TABLE authors (
    author_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    bio TEXT,
    UNIQUE KEY uq_author_name (first_name, last_name)
);

-- Table: publishers
CREATE TABLE publishers (
    publisher_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    address VARCHAR(300),
    phone VARCHAR(50),
    email VARCHAR(150),
    UNIQUE KEY uq_publisher_name (name)
);

-- Table: categories
CREATE TABLE categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description VARCHAR(255)
);

-- Table: books (logical book entry, one per ISBN/title)
CREATE TABLE books (
    book_id INT AUTO_INCREMENT PRIMARY KEY,
    isbn VARCHAR(20) NOT NULL,
    title VARCHAR(300) NOT NULL,
    publisher_id INT,
    category_id INT,
    publication_year YEAR,
    pages INT,
    language VARCHAR(50),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_books_isbn UNIQUE (isbn),
    FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- Junction table: book_authors (many-to-many between books and authors)
CREATE TABLE book_authors (
    book_id INT NOT NULL,
    author_id INT NOT NULL,
    contribution VARCHAR(100) DEFAULT 'author',
    PRIMARY KEY (book_id, author_id),
    FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (author_id) REFERENCES authors(author_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Table: book_copies (physical copies of a logical book)
CREATE TABLE book_copies (
    copy_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    accession_no VARCHAR(50) NOT NULL UNIQUE,
    acquisition_date DATE,
    price DECIMAL(10,2),
    status ENUM('available','on_loan','reserved','lost','maintenance') NOT NULL DEFAULT 'available',
    location VARCHAR(100), -- shelf or branch
    condition VARCHAR(100),
    FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Table: members (library patrons)
CREATE TABLE members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    membership_no VARCHAR(50) NOT NULL UNIQUE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE,
    phone VARCHAR(50),
    address VARCHAR(300),
    date_of_birth DATE,
    joined_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    status ENUM('active','suspended','inactive') NOT NULL DEFAULT 'active'
);

-- Table: staff (librarians)
CREATE TABLE staff (
    staff_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_no VARCHAR(50) NOT NULL UNIQUE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE,
    phone VARCHAR(50),
    role VARCHAR(100),
    hired_date DATE
);

-- Table: loans (records of book copy loans)
CREATE TABLE loans (
    loan_id INT AUTO_INCREMENT PRIMARY KEY,
    copy_id INT NOT NULL,
    member_id INT NOT NULL,
    staff_id INT, -- staff who processed the loan
    loan_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    due_date DATETIME NOT NULL,
    return_date DATETIME,
    fine_amount DECIMAL(8,2) DEFAULT 0.00,
    status ENUM('borrowed','returned','overdue','lost') NOT NULL DEFAULT 'borrowed',
    notes TEXT,
    FOREIGN KEY (copy_id) REFERENCES book_copies(copy_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (staff_id) REFERENCES staff(staff_id) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_loans_member (member_id),
    INDEX idx_loans_copy (copy_id)
);

-- Table: reservations (members reserve a book - not specific copy)
CREATE TABLE reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    member_id INT NOT NULL,
    reserved_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status ENUM('active','fulfilled','cancelled','expired') NOT NULL DEFAULT 'active',
    expires_at DATETIME,
    staff_id INT,
    FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (staff_id) REFERENCES staff(staff_id) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_res_book_member (book_id, member_id)
);

-- Table: fines (detailed fine records)
CREATE TABLE fines (
    fine_id INT AUTO_INCREMENT PRIMARY KEY,
    loan_id INT NOT NULL,
    amount DECIMAL(8,2) NOT NULL,
    issued_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    paid_at DATETIME,
    paid BOOLEAN DEFAULT FALSE,
    reason VARCHAR(255),
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Optional: tags for books (many-to-many)
CREATE TABLE tags (
    tag_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE book_tags (
    book_id INT NOT NULL,
    tag_id INT NOT NULL,
    PRIMARY KEY (book_id, tag_id),
    FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tags(tag_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Example view: current loans with member and book info
CREATE OR REPLACE VIEW vw_current_loans AS
SELECT
    l.loan_id,
    l.copy_id,
    bc.accession_no,
    b.title,
    m.member_id,
    CONCAT(m.first_name, ' ', m.last_name) AS member_name,
    l.loan_date,
    l.due_date,
    l.return_date,
    l.status,
    l.fine_amount
FROM loans l
JOIN book_copies bc ON l.copy_id = bc.copy_id
JOIN books b ON bc.book_id = b.book_id
JOIN members m ON l.member_id = m.member_id
WHERE l.status <> 'returned';

-- Helpful indexes
CREATE INDEX idx_books_title ON books(title);
CREATE INDEX idx_members_name ON members(last_name, first_name);
CREATE INDEX idx_copies_status ON book_copies(status);

-- Sample stored procedure to record a return and calculate fine (simple logic)
DELIMITER $$
CREATE PROCEDURE sp_return_book(IN p_loan_id INT, IN p_return_datetime DATETIME)
BEGIN
    DECLARE v_due DATETIME;
    DECLARE v_copy INT;
    DECLARE v_member INT;
    DECLARE v_days_over INT;
    DECLARE v_fine DECIMAL(8,2);

    SELECT due_date, copy_id, member_id INTO v_due, v_copy, v_member FROM loans WHERE loan_id = p_loan_id;

    IF v_due IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan not found or invalid';
    END IF;

    -- update loan return date and status
    UPDATE loans
    SET return_date = p_return_datetime,
        status = CASE WHEN p_return_datetime > due_date THEN 'overdue' ELSE 'returned' END
    WHERE loan_id = p_loan_id;

    -- compute a simple fine: 1.00 currency unit per day overdue
    IF p_return_datetime > v_due THEN
        SET v_days_over = DATEDIFF(DATE(p_return_datetime), DATE(v_due));
        SET v_fine = v_days_over * 1.00;
        INSERT INTO fines (loan_id, amount, issued_at, paid, reason) VALUES (p_loan_id, v_fine, p_return_datetime, FALSE, CONCAT('Overdue by ', v_days_over, ' days'));
        UPDATE loans SET fine_amount = v_fine WHERE loan_id = p_loan_id;
    END IF;

    -- mark the copy as available (if not lost)
    UPDATE book_copies
    SET status = 'available'
    WHERE copy_id = v_copy;
END$$
DELIMITER ;

-- Commit - end of schema
