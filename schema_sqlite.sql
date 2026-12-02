PRAGMA foreign_keys = ON;

-- Library Management System
-- MVP tables: members, books, borrowings, inventory.
-- Final-version tables: categories, book_copies, reviews, reservations, reading_history.

CREATE TABLE IF NOT EXISTS members (
    member_id       INTEGER PRIMARY KEY,
    full_name       TEXT NOT NULL CHECK (length(trim(full_name)) >= 2),
    email           TEXT NOT NULL UNIQUE CHECK (email LIKE '%_@_%._%'),
    phone           TEXT,
    joined_at       TEXT NOT NULL DEFAULT CURRENT_DATE,
    status          TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended', 'inactive'))
);

CREATE TABLE IF NOT EXISTS categories (
    category_id     INTEGER PRIMARY KEY,
    category_name   TEXT NOT NULL UNIQUE,
    dewey_code      TEXT UNIQUE,
    description     TEXT
);

CREATE TABLE IF NOT EXISTS books (
    book_id          INTEGER PRIMARY KEY,
    title            TEXT NOT NULL,
    authors          TEXT NOT NULL,
    isbn             TEXT NOT NULL UNIQUE CHECK (length(replace(isbn, '-', '')) IN (10, 13)),
    publication_year INTEGER NOT NULL CHECK (publication_year BETWEEN 1450 AND 2100),
    category_id      INTEGER REFERENCES categories(category_id) ON DELETE SET NULL,
    created_at       TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- MVP inventory: one row per title, updated by triggers in final version.
CREATE TABLE IF NOT EXISTS inventory (
    inventory_id       INTEGER PRIMARY KEY,
    book_id            INTEGER NOT NULL UNIQUE REFERENCES books(book_id) ON DELETE CASCADE,
    total_copies       INTEGER NOT NULL DEFAULT 0 CHECK (total_copies >= 0),
    available_copies   INTEGER NOT NULL DEFAULT 0 CHECK (available_copies BETWEEN 0 AND total_copies),
    shelf_location     TEXT
);

-- Final: each physical book is tracked separately.
CREATE TABLE IF NOT EXISTS book_copies (
    copy_id           INTEGER PRIMARY KEY,
    book_id           INTEGER NOT NULL REFERENCES books(book_id) ON DELETE CASCADE,
    barcode           TEXT NOT NULL UNIQUE,
    acquired_at       TEXT NOT NULL DEFAULT CURRENT_DATE,
    copy_status       TEXT NOT NULL DEFAULT 'available'
                    CHECK (copy_status IN ('available', 'borrowed', 'reserved', 'lost', 'damaged', 'retired')),
    condition_note    TEXT
);

CREATE TABLE IF NOT EXISTS borrowings (
    borrowing_id      INTEGER PRIMARY KEY,
    member_id         INTEGER NOT NULL REFERENCES members(member_id) ON DELETE RESTRICT,
    copy_id           INTEGER NOT NULL REFERENCES book_copies(copy_id) ON DELETE RESTRICT,
    borrowed_at       TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    due_date          TEXT NOT NULL,
    returned_at       TEXT,
    CHECK (date(due_date) >= date(borrowed_at)),
    CHECK (returned_at IS NULL OR datetime(returned_at) >= datetime(borrowed_at))
);

CREATE TABLE IF NOT EXISTS reviews (
    review_id         INTEGER PRIMARY KEY,
    member_id         INTEGER NOT NULL REFERENCES members(member_id) ON DELETE CASCADE,
    book_id           INTEGER NOT NULL REFERENCES books(book_id) ON DELETE CASCADE,
    rating            INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text       TEXT CHECK (length(review_text) <= 2000),
    reviewed_at       TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (member_id, book_id)
);

CREATE TABLE IF NOT EXISTS reservations (
    reservation_id    INTEGER PRIMARY KEY,
    member_id         INTEGER NOT NULL REFERENCES members(member_id) ON DELETE CASCADE,
    book_id           INTEGER NOT NULL REFERENCES books(book_id) ON DELETE CASCADE,
    reserved_at       TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at        TEXT,
    reservation_status TEXT NOT NULL DEFAULT 'active'
                    CHECK (reservation_status IN ('active', 'fulfilled', 'cancelled', 'expired')),
    CHECK (expires_at IS NULL OR datetime(expires_at) >= datetime(reserved_at))
);

CREATE TABLE IF NOT EXISTS reading_history (
    history_id        INTEGER PRIMARY KEY,
    member_id         INTEGER NOT NULL REFERENCES members(member_id) ON DELETE CASCADE,
    book_id           INTEGER NOT NULL REFERENCES books(book_id) ON DELETE CASCADE,
    borrowing_id      INTEGER NOT NULL UNIQUE REFERENCES borrowings(borrowing_id) ON DELETE CASCADE,
    finished_at       TEXT NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_active_borrowing_per_copy
ON borrowings(copy_id) WHERE returned_at IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_active_reservation_per_member_book
ON reservations(member_id, book_id) WHERE reservation_status = 'active';

CREATE INDEX IF NOT EXISTS idx_borrowings_member_due ON borrowings(member_id, due_date);
CREATE INDEX IF NOT EXISTS idx_reservations_book_status ON reservations(book_id, reservation_status);
CREATE INDEX IF NOT EXISTS idx_book_copies_book_status ON book_copies(book_id, copy_status);

CREATE TRIGGER IF NOT EXISTS trg_copy_added
AFTER INSERT ON book_copies
BEGIN
    INSERT INTO inventory (book_id, total_copies, available_copies)
    VALUES (NEW.book_id, 1, CASE WHEN NEW.copy_status = 'available' THEN 1 ELSE 0 END)
    ON CONFLICT(book_id) DO UPDATE SET
        total_copies = total_copies + 1,
        available_copies = available_copies + CASE WHEN NEW.copy_status = 'available' THEN 1 ELSE 0 END;
END;

CREATE TRIGGER IF NOT EXISTS trg_borrowing_created
BEFORE INSERT ON borrowings
FOR EACH ROW
WHEN (SELECT copy_status FROM book_copies WHERE copy_id = NEW.copy_id) <> 'available'
BEGIN
    SELECT RAISE(ABORT, 'Copy is not available for borrowing');
END;

CREATE TRIGGER IF NOT EXISTS trg_borrowing_checkout
AFTER INSERT ON borrowings
BEGIN
    UPDATE book_copies SET copy_status = 'borrowed' WHERE copy_id = NEW.copy_id;
    UPDATE inventory SET available_copies = available_copies - 1
      WHERE book_id = (SELECT book_id FROM book_copies WHERE copy_id = NEW.copy_id);
END;

CREATE TRIGGER IF NOT EXISTS trg_borrowing_returned
AFTER UPDATE OF returned_at ON borrowings
FOR EACH ROW WHEN OLD.returned_at IS NULL AND NEW.returned_at IS NOT NULL
BEGIN
    UPDATE book_copies SET copy_status = 'available' WHERE copy_id = NEW.copy_id;
    UPDATE inventory SET available_copies = available_copies + 1
      WHERE book_id = (SELECT book_id FROM book_copies WHERE copy_id = NEW.copy_id);
    INSERT INTO reading_history (member_id, book_id, borrowing_id, finished_at)
    SELECT NEW.member_id, c.book_id, NEW.borrowing_id, NEW.returned_at
    FROM book_copies c WHERE c.copy_id = NEW.copy_id;
END;

CREATE TRIGGER IF NOT EXISTS trg_review_requires_reading
BEFORE INSERT ON reviews
FOR EACH ROW
WHEN NOT EXISTS (
    SELECT 1 FROM reading_history
    WHERE member_id = NEW.member_id AND book_id = NEW.book_id
)
BEGIN
    SELECT RAISE(ABORT, 'A review requires completed reading history');
END;

-- Seed data
INSERT OR IGNORE INTO categories (category_id, category_name, dewey_code, description)
VALUES (1, 'Science Fiction', '813.54', 'Speculative fiction');

INSERT OR IGNORE INTO books (book_id, title, authors, isbn, publication_year, category_id)
VALUES (1, 'Dune', 'Frank Herbert', '9780441172719', 1965, 1);

INSERT OR IGNORE INTO members (member_id, full_name, email, phone)
VALUES (1, 'Olena Kovalenko', 'olena.kovalenko@example.com', '+380501112233');

INSERT OR IGNORE INTO book_copies (copy_id, book_id, barcode, copy_status)
VALUES (1, 1, 'LIB-000001', 'available');
