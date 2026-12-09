-- =============================================================
-- File:    01_row_counts.sql
-- Purpose: Confirm all source tables loaded correctly.
-- Schema:  investment_schema (all tables live here, not in public)
-- Notes:   Source tables are never altered; this project uses
--          read-only queries (DQL) and views only.
-- =============================================================

SET search_path TO investment_schema, public;

SELECT 'accounts'     AS table_name, COUNT(*) AS row_count FROM accounts_master
UNION ALL SELECT 'transactions', COUNT(*) FROM wallet_transactions
UNION ALL SELECT 'holdings',     COUNT(*) FROM portfolio_holdings
UNION ALL SELECT 'products',     COUNT(*) FROM investment_products
UNION ALL SELECT 'cards',        COUNT(*) FROM payment_methods
UNION ALL SELECT 'rules',        COUNT(*) FROM auto_invest_rules;