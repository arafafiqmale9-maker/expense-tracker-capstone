-- =====================================================
-- Mobile Money Expense Tracker - final database
-- 5 tables: users, accounts, categories, expenses, budgets
-- Import in phpMyAdmin: Import tab > choose this file > Go
-- =====================================================

CREATE DATABASE IF NOT EXISTS expense_tracker
  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE expense_tracker;

-- 1. users  (Register and Login screens)
CREATE TABLE users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  full_name     VARCHAR(100) NOT NULL,
  email         VARCHAR(150) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,          -- bcrypt hash, never the plain password
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. accounts  (Account dropdown on the Add Expense screen)
CREATE TABLE accounts (
  id       INT AUTO_INCREMENT PRIMARY KEY,
  user_id  INT NOT NULL,
  name     VARCHAR(50) NOT NULL,                -- MTN MoMo, Airtel Money, Cash
  UNIQUE KEY uq_user_account (user_id, name),
  CONSTRAINT fk_accounts_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 3. categories  (Category dropdown, History and Summary screens)
CREATE TABLE categories (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  name  VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 4. expenses  (Add Expense, History, Dashboard, Summary screens)
CREATE TABLE expenses (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  account_id    INT NOT NULL,
  category_id   INT NOT NULL,
  amount        DECIMAL(12,2) NOT NULL CHECK (amount > 0),   -- UGX
  expense_date  DATE NOT NULL,
  description   VARCHAR(255) NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_expenses_account
    FOREIGN KEY (account_id)  REFERENCES accounts(id)   ON DELETE CASCADE,
  CONSTRAINT fk_expenses_category
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 5. budgets  (Budget screen: one budget per user per month)
CREATE TABLE budgets (
  id       INT AUTO_INCREMENT PRIMARY KEY,
  user_id  INT NOT NULL,
  month    CHAR(7) NOT NULL,                    -- format YYYY-MM, e.g. 2026-10
  amount   DECIMAL(12,2) NOT NULL CHECK (amount > 0),   -- UGX
  UNIQUE KEY uq_user_month (user_id, month),
  CONSTRAINT fk_budgets_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Fixed list of categories (added once)
INSERT INTO categories (name) VALUES
  ('Food'), ('Transport'), ('Airtime'),
  ('Accommodation'), ('Data'), ('Clothing');

-- =====================================================
-- NOTES FOR THE BACKEND (not run on import)
-- =====================================================

-- When a user registers, the backend also creates their 3 accounts:
--   INSERT INTO accounts (user_id, name) VALUES
--     (<new_user_id>, 'MTN MoMo'), (<new_user_id>, 'Airtel Money'), (<new_user_id>, 'Cash');

-- Dashboard / Budget: total spent this month for one user
--   SELECT COALESCE(SUM(e.amount), 0) AS spent
--   FROM expenses e JOIN accounts a ON a.id = e.account_id
--   WHERE a.user_id = ? AND DATE_FORMAT(e.expense_date, '%Y-%m') = ?;
--   Remaining = budgets.amount - spent

-- Summary screen: spending per category this month
--   SELECT c.name, SUM(e.amount) AS total
--   FROM expenses e
--   JOIN accounts a   ON a.id = e.account_id
--   JOIN categories c ON c.id = e.category_id
--   WHERE a.user_id = ? AND DATE_FORMAT(e.expense_date, '%Y-%m') = ?
--   GROUP BY c.name;
--   Percentage = total / month total * 100

-- History screen: all expenses for one user, newest first
--   SELECT e.id, c.name AS category, e.description, e.expense_date, e.amount
--   FROM expenses e
--   JOIN accounts a   ON a.id = e.account_id
--   JOIN categories c ON c.id = e.category_id
--   WHERE a.user_id = ?
--   ORDER BY e.expense_date DESC, e.id DESC;
