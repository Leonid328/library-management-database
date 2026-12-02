PRAGMA foreign_keys = ON;

-- Each section demonstrates Create, Read, Update, and Delete for one table.
-- IDs used in DELETE statements are example records only.

-- MEMBERS (MVP)
INSERT INTO members (full_name, email, phone) VALUES ('Andrii Melnyk', 'andrii.melnyk@example.com', '+380671234567');
SELECT member_id, full_name, email, status FROM members ORDER BY member_id;
UPDATE members SET phone = '+380671112233' WHERE email = 'andrii.melnyk@example.com';
DELETE FROM members WHERE email = 'andrii.melnyk@example.com' AND NOT EXISTS (SELECT 1 FROM borrowings b WHERE b.member_id = members.member_id);

-- CATEGORIES (Final)
INSERT INTO categories (category_name, dewey_code, description) VALUES ('History', '900', 'History and geography');
SELECT * FROM categories ORDER BY category_name;
UPDATE categories SET description = 'World history and geography' WHERE category_name = 'History';
DELETE FROM categories WHERE category_name = 'History' AND NOT EXISTS (SELECT 1 FROM books WHERE category_id = categories.category_id);

-- BOOKS (MVP)
INSERT INTO books (title, authors, isbn, publication_year) VALUES ('The Hobbit', 'J. R. R. Tolkien', '9780547928227', 1937);
SELECT b.book_id, b.title, b.authors, b.isbn, c.category_name FROM books b LEFT JOIN categories c USING(category_id);
UPDATE books SET publication_year = 1937 WHERE isbn = '9780547928227';
DELETE FROM books WHERE isbn = '9780547928227' AND NOT EXISTS (SELECT 1 FROM book_copies WHERE book_id = books.book_id);

-- INVENTORY (MVP; normally maintained by copy triggers)
SELECT b.title, i.total_copies, i.available_copies, i.shelf_location FROM inventory i JOIN books b USING(book_id);
UPDATE inventory SET shelf_location = 'A-12' WHERE book_id = 1;
DELETE FROM inventory WHERE book_id = -1;

-- BOOK COPIES (Final)
INSERT INTO book_copies (book_id, barcode, copy_status, condition_note) VALUES (1, 'LIB-DEMO-001', 'available', 'New');
SELECT c.copy_id, b.title, c.barcode, c.copy_status FROM book_copies c JOIN books b USING(book_id);
UPDATE book_copies SET condition_note = 'Good' WHERE barcode = 'LIB-DEMO-001';
DELETE FROM book_copies WHERE barcode = 'LIB-DEMO-001' AND copy_status = 'available';

-- BORROWINGS (MVP)
INSERT INTO borrowings (member_id, copy_id, due_date) VALUES (1, 1, date('now', '+14 days'));
SELECT br.borrowing_id, m.full_name, b.title, br.borrowed_at, br.due_date, br.returned_at
FROM borrowings br JOIN members m USING(member_id) JOIN book_copies c USING(copy_id) JOIN books b USING(book_id);
UPDATE borrowings SET returned_at = CURRENT_TIMESTAMP WHERE borrowing_id = (SELECT max(borrowing_id) FROM borrowings);
DELETE FROM borrowings WHERE borrowing_id = -1;

-- REVIEWS (Final; run after the borrowing return above)
INSERT INTO reviews (member_id, book_id, rating, review_text) VALUES (1, 1, 5, 'Excellent world-building.');
SELECT r.review_id, m.full_name, b.title, r.rating, r.review_text FROM reviews r JOIN members m USING(member_id) JOIN books b USING(book_id);
UPDATE reviews SET rating = 4, review_text = 'Strong world-building and memorable characters.' WHERE member_id = 1 AND book_id = 1;
DELETE FROM reviews WHERE member_id = 1 AND book_id = 1;

-- RESERVATIONS (Final)
INSERT INTO reservations (member_id, book_id, expires_at) VALUES (1, 1, datetime('now', '+2 days'));
SELECT rs.reservation_id, m.full_name, b.title, rs.reservation_status, rs.reserved_at FROM reservations rs JOIN members m USING(member_id) JOIN books b USING(book_id);
UPDATE reservations SET reservation_status = 'cancelled' WHERE member_id = 1 AND book_id = 1 AND reservation_status = 'active';
DELETE FROM reservations WHERE member_id = 1 AND book_id = 1 AND reservation_status = 'cancelled';

-- READING HISTORY (Final; written automatically upon return)
SELECT h.history_id, m.full_name, b.title, h.finished_at
FROM reading_history h JOIN members m USING(member_id) JOIN books b USING(book_id)
ORDER BY h.finished_at DESC;
UPDATE reading_history SET finished_at = finished_at WHERE history_id = -1;
DELETE FROM reading_history WHERE history_id = -1;

