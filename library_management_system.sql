-- -----------------------------------------------
-- DROP existing tables 
-- -----------------------------------------------
DROP TABLE IF EXISTS fine_payments;
DROP TABLE IF EXISTS book_reservations;
DROP TABLE IF EXISTS borrow_records;
DROP TABLE IF EXISTS book_copies;
DROP TABLE IF EXISTS books;
DROP TABLE IF EXISTS authors;
DROP TABLE IF EXISTS publishers;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS members;
DROP TABLE IF EXISTS membership_types;
DROP TABLE IF EXISTS librarians;

-- ================================================================
--  SCHEMA DESIGN
-- ================================================================

-- 1. MEMBERSHIP TYPES
CREATE TABLE membership_types (
    type_id       INT           AUTO_INCREMENT PRIMARY KEY,
    type_name     VARCHAR(50)   NOT NULL UNIQUE,
    max_books     INT           NOT NULL DEFAULT 3,
    duration_days INT           NOT NULL DEFAULT 365,
    fee           DECIMAL(8,2)  NOT NULL DEFAULT 0.00,
    CONSTRAINT chk_max_books CHECK (max_books > 0)
);

-- 2. MEMBERS
CREATE TABLE members (
    member_id     INT           AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100)  NOT NULL,
    email         VARCHAR(100)  NOT NULL UNIQUE,
    phone         VARCHAR(20),
    address       VARCHAR(255),
    dob           DATE,
    type_id       INT           NOT NULL,
    join_date     DATE          NOT NULL DEFAULT (CURRENT_DATE),
    expiry_date   DATE          NOT NULL,
    status        ENUM('Active','Suspended','Expired') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_member_type FOREIGN KEY (type_id)
        REFERENCES membership_types(type_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 3. LIBRARIANS
CREATE TABLE librarians (
    librarian_id  INT           AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100)  NOT NULL,
    email         VARCHAR(100)  NOT NULL UNIQUE,
    phone         VARCHAR(20),
    hire_date     DATE          NOT NULL,
    salary        DECIMAL(10,2) NOT NULL,
    role          ENUM('Head Librarian','Senior Librarian','Assistant') NOT NULL DEFAULT 'Assistant'
);

-- 4. CATEGORIES
CREATE TABLE categories (
    category_id   INT           AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(80)   NOT NULL UNIQUE,
    description   TEXT
);

-- 5. PUBLISHERS
CREATE TABLE publishers (
    publisher_id  INT           AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(150)  NOT NULL UNIQUE,
    country       VARCHAR(80),
    website       VARCHAR(200),
    email         VARCHAR(100)
);

-- 6. AUTHORS
CREATE TABLE authors (
    author_id     INT           AUTO_INCREMENT PRIMARY KEY,
    first_name    VARCHAR(80)   NOT NULL,
    last_name     VARCHAR(80)   NOT NULL,
    nationality   VARCHAR(80),
    bio           TEXT,
    CONSTRAINT uq_author UNIQUE (first_name, last_name)
);

-- 7. BOOKS
CREATE TABLE books (
    book_id       INT           AUTO_INCREMENT PRIMARY KEY,
    isbn          VARCHAR(20)   NOT NULL UNIQUE,
    title         VARCHAR(255)  NOT NULL,
    author_id     INT           NOT NULL,
    publisher_id  INT           NOT NULL,
    category_id   INT           NOT NULL,
    pub_year      YEAR          NOT NULL,
    edition       VARCHAR(20),
    language      VARCHAR(50)   NOT NULL DEFAULT 'English',
    total_copies  INT           NOT NULL DEFAULT 1,
    CONSTRAINT fk_book_author    FOREIGN KEY (author_id)    REFERENCES authors(author_id)    ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_book_publisher FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_book_category  FOREIGN KEY (category_id)  REFERENCES categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_copies CHECK (total_copies >= 0)
);

-- 8. BOOK COPIES  (physical copies on shelves)
CREATE TABLE book_copies (
    copy_id       INT           AUTO_INCREMENT PRIMARY KEY,
    book_id       INT           NOT NULL,
    shelf_location VARCHAR(30)  NOT NULL,
    condition_status ENUM('New','Good','Fair','Poor','Lost') NOT NULL DEFAULT 'Good',
    is_available  TINYINT(1)    NOT NULL DEFAULT 1,
    CONSTRAINT fk_copy_book FOREIGN KEY (book_id)
        REFERENCES books(book_id)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- 9. BORROW RECORDS
CREATE TABLE borrow_records (
    borrow_id     INT           AUTO_INCREMENT PRIMARY KEY,
    copy_id       INT           NOT NULL,
    member_id     INT           NOT NULL,
    librarian_id  INT           NOT NULL,
    borrow_date   DATE          NOT NULL DEFAULT (CURRENT_DATE),
    due_date      DATE          NOT NULL,
    return_date   DATE,
    status        ENUM('Borrowed','Returned','Overdue','Lost') NOT NULL DEFAULT 'Borrowed',
    CONSTRAINT fk_borrow_copy      FOREIGN KEY (copy_id)      REFERENCES book_copies(copy_id)  ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_borrow_member    FOREIGN KEY (member_id)    REFERENCES members(member_id)    ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_borrow_librarian FOREIGN KEY (librarian_id) REFERENCES librarians(librarian_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_due_date CHECK (due_date > borrow_date)
);

-- 10. BOOK RESERVATIONS
CREATE TABLE book_reservations (
    reservation_id INT          AUTO_INCREMENT PRIMARY KEY,
    book_id        INT          NOT NULL,
    member_id      INT          NOT NULL,
    reserved_on    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_on     DATE         NOT NULL,
    status         ENUM('Pending','Fulfilled','Cancelled','Expired') NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_res_book   FOREIGN KEY (book_id)   REFERENCES books(book_id)   ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_res_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 11. FINE PAYMENTS
CREATE TABLE fine_payments (
    payment_id    INT           AUTO_INCREMENT PRIMARY KEY,
    borrow_id     INT           NOT NULL UNIQUE,
    fine_amount   DECIMAL(8,2)  NOT NULL,
    paid_amount   DECIMAL(8,2)  NOT NULL DEFAULT 0.00,
    payment_date  DATETIME,
    status        ENUM('Unpaid','Partial','Paid','Waived') NOT NULL DEFAULT 'Unpaid',
    CONSTRAINT fk_fine_borrow FOREIGN KEY (borrow_id)
        REFERENCES borrow_records(borrow_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_fine_positive  CHECK (fine_amount >= 0),
    CONSTRAINT chk_paid_positive  CHECK (paid_amount >= 0)
);

-- ================================================================
--  SAMPLE DATA
-- ================================================================

-- Membership types
INSERT INTO membership_types (type_name, max_books, duration_days, fee) VALUES
('Student',    3,  365,  500.00),
('Faculty',    8,  365, 1000.00),
('General',    5,  365,  800.00),
('Premium',   10,  365, 1500.00);

-- Librarians
INSERT INTO librarians (full_name, email, phone, hire_date, salary, role) VALUES
('Ali Hassan',     'ali.hassan@riphah.edu.pk',    '0300-1111111', '2018-01-10', 85000.00, 'Head Librarian'),
('Sara Ahmed',     'sara.ahmed@riphah.edu.pk',    '0311-2222222', '2020-03-15', 60000.00, 'Senior Librarian'),
('Umar Farooq',    'umar.farooq@riphah.edu.pk',   '0322-3333333', '2022-07-01', 45000.00, 'Assistant'),
('Nadia Khan',     'nadia.khan@riphah.edu.pk',    '0333-4444444', '2021-09-10', 50000.00, 'Assistant');

-- Categories
INSERT INTO categories (name, description) VALUES
('Computer Science', 'Programming, Algorithms, AI, DBMS'),
('Mathematics',      'Calculus, Discrete Math, Statistics'),
('Physics',          'Classical and Modern Physics'),
('Literature',       'Urdu and English Literature'),
('Islamic Studies',  'Quran, Hadith, Fiqh'),
('Management',       'Business, HRM, Marketing');

-- Publishers
INSERT INTO publishers (name, country, email) VALUES
('Pearson Education',    'USA',   'info@pearson.com'),
('McGraw-Hill',          'USA',   'info@mcgrawhill.com'),
('Wiley',                'USA',   'info@wiley.com'),
('O\'Reilly Media',      'USA',   'info@oreilly.com'),
('Oxford University Press','UK',  'info@oup.com');

-- Authors
INSERT INTO authors (first_name, last_name, nationality) VALUES
('Abraham',  'Silberschatz', 'American'),
('Ramez',    'Elmasri',      'American'),
('Thomas',   'Cormen',       'American'),
('Andrew',   'Tanenbaum',    'American'),
('Herbert',  'Schildt',      'American'),
('Knuth',    'Donald',       'American'),
('George',   'Orwell',       'British');

-- Books
INSERT INTO books (isbn, title, author_id, publisher_id, category_id, pub_year, edition, total_copies) VALUES
('978-0-07-352332-3', 'Database System Concepts',             1, 2, 1, 2020, '7th', 5),
('978-0-13-468501-8', 'Fundamentals of Database Systems',     2, 1, 1, 2016, '7th', 4),
('978-0-26-204630-5', 'Introduction to Algorithms',           3, 3, 2, 2022, '4th', 6),
('978-0-13-603835-4', 'Computer Networks',                    4, 1, 1, 2021, '6th', 3),
('978-0-07-170721-1', 'Java: The Complete Reference',         5, 2, 1, 2022, '12th',4),
('978-0-20-188935-4', 'The Art of Computer Programming',      6, 1, 1, 2011, '3rd', 2),
('978-0-45-228423-4', 'Nineteen Eighty-Four',                 7, 5, 4, 1949, '1st', 3);

-- Book copies
INSERT INTO book_copies (book_id, shelf_location, condition_status, is_available) VALUES
-- Book 1 – 5 copies
(1,'A1-01','Good',1),(1,'A1-02','Good',1),(1,'A1-03','Fair',1),(1,'A1-04','Good',0),(1,'A1-05','New',1),
-- Book 2 – 4 copies
(2,'A1-06','Good',1),(2,'A1-07','Good',1),(2,'A1-08','Fair',0),(2,'A1-09','Good',1),
-- Book 3 – 6 copies
(3,'B2-01','Good',1),(3,'B2-02','New',1),(3,'B2-03','Good',0),(3,'B2-04','Fair',1),(3,'B2-05','Good',1),(3,'B2-06','Good',1),
-- Book 4 – 3 copies
(4,'C3-01','Good',1),(4,'C3-02','Fair',1),(4,'C3-03','Good',0),
-- Book 5 – 4 copies
(5,'C3-04','New',1),(5,'C3-05','Good',1),(5,'C3-06','Good',1),(5,'C3-07','Fair',0),
-- Book 6 – 2 copies
(6,'D4-01','Good',0),(6,'D4-02','Fair',1),
-- Book 7 – 3 copies
(7,'D4-03','Good',1),(7,'D4-04','Good',1),(7,'D4-05','Fair',1);

-- Members
INSERT INTO members (full_name, email, phone, address, dob, type_id, join_date, expiry_date, status) VALUES
('Ahmed Raza',      'ahmed.raza@student.riphah.edu.pk',   '0300-5551001', 'I-14 Islamabad', '2002-03-12', 1, '2025-09-01', '2026-08-31', 'Active'),
('Fatima Malik',    'fatima.malik@student.riphah.edu.pk', '0311-5552002', 'G-11 Islamabad', '2003-07-22', 1, '2025-09-01', '2026-08-31', 'Active'),
('Dr. Tariq Mehmood','tariq.mehmood@riphah.edu.pk',       '0333-5553003', 'F-7 Islamabad',  '1975-01-05', 2, '2024-01-15', '2025-01-14', 'Expired'),
('Bilal Sheikh',    'bilal.sheikh@gmail.com',              '0344-5554004', 'Rawalpindi',     '1998-11-30', 3, '2025-06-01', '2026-05-31', 'Active'),
('Zara Siddiqui',   'zara.siddiqui@student.riphah.edu.pk','0355-5555005', 'I-14 Islamabad', '2004-05-18', 1, '2025-09-01', '2026-08-31', 'Active'),
('Hassan Ali',      'hassan.ali@faculty.riphah.edu.pk',   '0366-5556006', 'E-11 Islamabad', '1980-09-25', 2, '2025-01-01', '2025-12-31', 'Active'),
('Sana Iqbal',      'sana.iqbal@gmail.com',               '0377-5557007', 'Bahria Town',    '1995-02-14', 4, '2025-03-01', '2026-02-28', 'Active');

-- Borrow Records (some overdue)
INSERT INTO borrow_records (copy_id, member_id, librarian_id, borrow_date, due_date, return_date, status) VALUES
(4,  1, 2, '2025-12-01','2025-12-15','2025-12-14','Returned'),
(8,  2, 2, '2026-01-10','2026-01-24', NULL,       'Overdue'),
(3,  5, 3, '2026-02-01','2026-02-15','2026-02-13','Returned'),
(12, 4, 1, '2026-03-05','2026-03-19', NULL,       'Overdue'),
(17, 6, 2, '2026-04-01','2026-04-15','2026-04-10','Returned'),
(21, 7, 3, '2026-04-10','2026-04-24', NULL,       'Borrowed'),
(23, 1, 1, '2026-04-15','2026-04-29','2026-04-28','Returned'),
(25, 5, 2, '2026-05-01','2026-05-15', NULL,       'Borrowed');

-- Fines (for overdue records)
INSERT INTO fine_payments (borrow_id, fine_amount, paid_amount, payment_date, status) VALUES
(2, 280.00,   0.00, NULL,                'Unpaid'),
(4, 420.00, 200.00, '2026-04-02 10:00:00','Partial');

-- Reservations
INSERT INTO book_reservations (book_id, member_id, reserved_on, expires_on, status) VALUES
(1, 3, '2026-04-20 09:00:00', '2026-04-27', 'Expired'),
(3, 2, '2026-05-01 11:30:00', '2026-05-08', 'Pending'),
(6, 5, '2026-05-05 14:00:00', '2026-05-12', 'Pending');

-- ================================================================
--  STORED PROCEDURES
-- ================================================================

DELIMITER $$

-- Procedure: Issue a book to a member
CREATE PROCEDURE issue_book(
    IN p_copy_id    INT,
    IN p_member_id  INT,
    IN p_lib_id     INT,
    IN p_days       INT
)
BEGIN
    DECLARE v_available TINYINT;
    DECLARE v_member_status VARCHAR(20);
    DECLARE v_borrowed_count INT;
    DECLARE v_max_books INT;

    SELECT is_available INTO v_available FROM book_copies WHERE copy_id = p_copy_id;
    SELECT m.status, COUNT(br.borrow_id), mt.max_books
      INTO v_member_status, v_borrowed_count, v_max_books
      FROM members m
      JOIN membership_types mt ON m.type_id = mt.type_id
      LEFT JOIN borrow_records br ON br.member_id = m.member_id AND br.status = 'Borrowed'
     WHERE m.member_id = p_member_id
     GROUP BY m.status, mt.max_books;

    IF v_available = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Copy not available';
    ELSEIF v_member_status != 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member is not active';
    ELSEIF v_borrowed_count >= v_max_books THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member borrow limit reached';
    ELSE
        INSERT INTO borrow_records (copy_id, member_id, librarian_id, borrow_date, due_date, status)
        VALUES (p_copy_id, p_member_id, p_lib_id, CURDATE(), DATE_ADD(CURDATE(), INTERVAL p_days DAY), 'Borrowed');

        UPDATE book_copies SET is_available = 0 WHERE copy_id = p_copy_id;
        SELECT 'Book issued successfully' AS message;
    END IF;
END$$

-- Procedure: Return a book and calculate fine
CREATE PROCEDURE return_book(
    IN p_borrow_id  INT,
    IN p_condition  VARCHAR(20)
)
BEGIN
    DECLARE v_due_date   DATE;
    DECLARE v_copy_id    INT;
    DECLARE v_fine       DECIMAL(8,2) DEFAULT 0;
    DECLARE v_days_late  INT;

    SELECT due_date, copy_id INTO v_due_date, v_copy_id
      FROM borrow_records WHERE borrow_id = p_borrow_id;

    SET v_days_late = DATEDIFF(CURDATE(), v_due_date);

    IF v_days_late > 0 THEN
        SET v_fine = v_days_late * 20;   -- PKR 20 per day late
        INSERT INTO fine_payments (borrow_id, fine_amount, status)
        VALUES (p_borrow_id, v_fine, 'Unpaid')
        ON DUPLICATE KEY UPDATE fine_amount = v_fine;
    END IF;

    UPDATE borrow_records
       SET return_date = CURDATE(), status = 'Returned'
     WHERE borrow_id = p_borrow_id;

    UPDATE book_copies
       SET is_available = 1, condition_status = p_condition
     WHERE copy_id = v_copy_id;

    SELECT CONCAT('Book returned. Fine: PKR ', IFNULL(v_fine, 0)) AS message;
END$$

DELIMITER ;

-- ================================================================
--  VIEWS
-- ================================================================

-- View: Available books with full details
CREATE OR REPLACE VIEW v_available_books AS
SELECT
    b.book_id,
    b.isbn,
    b.title,
    CONCAT(a.first_name,' ',a.last_name) AS author,
    p.name                               AS publisher,
    c.name                               AS category,
    b.pub_year,
    b.edition,
    COUNT(bc.copy_id)                    AS available_copies
FROM books b
JOIN authors      a  ON b.author_id    = a.author_id
JOIN publishers   p  ON b.publisher_id = p.publisher_id
JOIN categories   c  ON b.category_id  = c.category_id
JOIN book_copies  bc ON b.book_id      = bc.book_id
WHERE bc.is_available = 1
GROUP BY b.book_id, b.isbn, b.title, author, publisher, category, b.pub_year, b.edition;

-- View: Currently borrowed books
CREATE OR REPLACE VIEW v_current_borrows AS
SELECT
    br.borrow_id,
    m.full_name                            AS member_name,
    m.email,
    b.title                                AS book_title,
    bc.shelf_location,
    br.borrow_date,
    br.due_date,
    DATEDIFF(CURDATE(), br.due_date)       AS days_overdue,
    l.full_name                            AS issued_by
FROM borrow_records br
JOIN members      m  ON br.member_id    = m.member_id
JOIN book_copies  bc ON br.copy_id      = bc.copy_id
JOIN books        b  ON bc.book_id      = b.book_id
JOIN librarians   l  ON br.librarian_id = l.librarian_id
WHERE br.status IN ('Borrowed','Overdue');

-- View: Unpaid fines summary
CREATE OR REPLACE VIEW v_unpaid_fines AS
SELECT
    fp.payment_id,
    m.full_name                             AS member_name,
    b.title                                 AS book_title,
    br.due_date,
    fp.fine_amount,
    fp.paid_amount,
    fp.fine_amount - fp.paid_amount         AS balance,
    fp.status
FROM fine_payments fp
JOIN borrow_records br ON fp.borrow_id  = br.borrow_id
JOIN book_copies    bc ON br.copy_id    = bc.copy_id
JOIN books          b  ON bc.book_id    = b.book_id
JOIN members        m  ON br.member_id  = m.member_id
WHERE fp.status IN ('Unpaid','Partial');

-- ================================================================
--  ADVANCED SQL QUERIES
-- ================================================================

-- Q1: Books never borrowed (LEFT JOIN)
SELECT b.title, CONCAT(a.first_name,' ',a.last_name) AS author, c.name AS category
FROM books b
JOIN authors a ON b.author_id = a.author_id
JOIN categories c ON b.category_id = c.category_id
LEFT JOIN book_copies bc ON b.book_id = bc.book_id
LEFT JOIN borrow_records br ON bc.copy_id = br.copy_id
WHERE br.borrow_id IS NULL;

-- Q2: Most borrowed books (Aggregation + ORDER BY)
SELECT
    b.title,
    CONCAT(a.first_name,' ',a.last_name) AS author,
    COUNT(br.borrow_id)                  AS times_borrowed
FROM books b
JOIN authors a ON b.author_id = a.author_id
JOIN book_copies bc ON b.book_id = bc.book_id
JOIN borrow_records br ON bc.copy_id = br.copy_id
GROUP BY b.book_id, b.title, author
ORDER BY times_borrowed DESC
LIMIT 5;

-- Q3: Members with overdue books and outstanding fines (Multi-table JOIN)
SELECT
    m.full_name,
    m.email,
    m.phone,
    b.title                         AS overdue_book,
    br.due_date,
    DATEDIFF(CURDATE(),br.due_date) AS days_overdue,
    IFNULL(fp.fine_amount,0)        AS total_fine,
    IFNULL(fp.paid_amount,0)        AS paid,
    IFNULL(fp.fine_amount - fp.paid_amount, 0) AS balance
FROM members m
JOIN borrow_records br ON m.member_id = br.member_id
JOIN book_copies bc    ON br.copy_id  = bc.copy_id
JOIN books b           ON bc.book_id  = b.book_id
LEFT JOIN fine_payments fp ON br.borrow_id = fp.borrow_id
WHERE br.status = 'Overdue'
ORDER BY days_overdue DESC;

-- Q4: Category-wise borrowing statistics (GROUP BY + HAVING)
SELECT
    c.name                         AS category,
    COUNT(br.borrow_id)            AS total_borrows,
    COUNT(DISTINCT b.book_id)      AS unique_books,
    COUNT(DISTINCT br.member_id)   AS unique_members,
    SUM(CASE WHEN br.status = 'Overdue' THEN 1 ELSE 0 END) AS overdue_count
FROM categories c
JOIN books b ON c.category_id = b.category_id
JOIN book_copies bc ON b.book_id = bc.book_id
JOIN borrow_records br ON bc.copy_id = br.copy_id
GROUP BY c.category_id, c.name
HAVING total_borrows > 0
ORDER BY total_borrows DESC;

-- Q5: Members who borrowed more books than the average (Nested/Subquery)
SELECT
    m.full_name,
    mt.type_name                    AS membership,
    COUNT(br.borrow_id)             AS books_borrowed
FROM members m
JOIN membership_types mt ON m.type_id = mt.type_id
JOIN borrow_records   br ON m.member_id = br.member_id
GROUP BY m.member_id, m.full_name, mt.type_name
HAVING books_borrowed > (
    SELECT AVG(borrow_count) FROM (
        SELECT COUNT(*) AS borrow_count
        FROM borrow_records
        GROUP BY member_id
    ) AS sub
)
ORDER BY books_borrowed DESC;

-- Q6: Monthly borrowing trend (DATE functions + GROUP BY)
SELECT
    YEAR(borrow_date)  AS yr,
    MONTH(borrow_date) AS mo,
    MONTHNAME(borrow_date) AS month_name,
    COUNT(*)           AS total_borrows,
    SUM(CASE WHEN status='Returned' THEN 1 ELSE 0 END) AS returned,
    SUM(CASE WHEN status='Overdue'  THEN 1 ELSE 0 END) AS overdue
FROM borrow_records
GROUP BY yr, mo, month_name
ORDER BY yr, mo;

-- Q7: Fine collection report (Aggregation)
SELECT
    IFNULL(SUM(fine_amount),0)  AS total_fines_generated,
    IFNULL(SUM(paid_amount),0)  AS total_collected,
    IFNULL(SUM(fine_amount - paid_amount),0) AS total_outstanding,
    COUNT(CASE WHEN status='Unpaid'  THEN 1 END) AS unpaid_count,
    COUNT(CASE WHEN status='Partial' THEN 1 END) AS partial_count,
    COUNT(CASE WHEN status='Paid'    THEN 1 END) AS paid_count
FROM fine_payments;

-- Q8: Books reserved but not yet available (Correlated Subquery)
SELECT
    m.full_name,
    b.title,
    r.reserved_on,
    r.expires_on,
    (SELECT COUNT(*) FROM book_copies bc2
     WHERE bc2.book_id = b.book_id AND bc2.is_available = 0) AS copies_out
FROM book_reservations r
JOIN members m ON r.member_id = m.member_id
JOIN books   b ON r.book_id   = b.book_id
WHERE r.status = 'Pending';

-- Q9: Librarian performance report
SELECT
    l.full_name                    AS librarian,
    l.role,
    COUNT(br.borrow_id)            AS total_issues,
    COUNT(CASE WHEN br.status='Returned' THEN 1 END) AS books_returned,
    COUNT(CASE WHEN br.status='Overdue'  THEN 1 END) AS books_overdue
FROM librarians l
LEFT JOIN borrow_records br ON l.librarian_id = br.librarian_id
GROUP BY l.librarian_id, l.full_name, l.role
ORDER BY total_issues DESC;

-- Q10: Members with expired memberships still holding books (JOIN + Subquery)
SELECT m.full_name, m.email, m.expiry_date, b.title
FROM members m
JOIN borrow_records br ON m.member_id = br.member_id
JOIN book_copies bc ON br.copy_id = bc.copy_id
JOIN books b ON bc.book_id = b.book_id
WHERE m.expiry_date < CURDATE()
  AND br.status IN ('Borrowed','Overdue');

-- ================================================================
--  END OF SCRIPT
-- ================================================================
