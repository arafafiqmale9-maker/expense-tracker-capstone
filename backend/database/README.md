# Backend: Mobile Money Expense Tracker

REST API for the Mobile Money Expense Tracker app. It returns JSON over HTTP and stores data in a relational database.

Backend lead: Juuko Ryan

## Technology

- API: FastAPI (Python)
- Database: MySQL (run through XAMPP)
- Security: bcrypt password hashing and token authentication

## Database

The database is called `expense_tracker` and has five tables: `users`, `accounts`, `categories`, `expenses` and `budgets`.

The script is in `database/expense_tracker_db.sql`. To create the database:

1. Start Apache and MySQL in XAMPP.
2. Open `http://localhost/phpmyadmin`.
3. Click **Import**, choose `database/expense_tracker_db.sql` and click **Go**.

The table design is explained in the design document (`docs/Design_Document.pdf`).

## API

The endpoints are listed in section 7 of the design document. Interactive API documentation will be available at `/docs` when the server is running.

## How to run

Run instructions will be added here as the API is built (due 8 November 2026).

## Status

- [x] Database schema written
- [ ] Register and login
- [ ] Expenses endpoints
- [ ] Budgets, dashboard and summary endpoints
- [ ] Validation and documentation
