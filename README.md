# Library Management System

Database design project, Variant 1.

## Files

- `library_er_diagram.pdf` - ER diagram for submission.
- `er_diagram.svg` - ER diagram in SVG format.
- `schema_postgresql.sql` - PostgreSQL DDL for Task 4.
- `schema_sqlite.sql` - SQLite schema with sample data.
- `crud_examples.sql` - CRUD queries for the database tables.

## MVP

The MVP includes members, books, inventory, and borrowings.

## Final version

The final version adds categories, physical book copies, reviews, reservations, and reading history.

## PostgreSQL

Run the DDL file in PostgreSQL 14 or newer:

```sql
\i schema_postgresql.sql
```

Contribution: Leonid Bondarenko designed the schema, table relationships, SQL files, and ER diagram.
