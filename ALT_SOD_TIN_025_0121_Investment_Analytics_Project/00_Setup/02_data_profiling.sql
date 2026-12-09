-- =============================================================
-- File:    02_data_profiling.sql
-- Purpose: Surface the known data-quality issues before cleaning.
-- Naming:  Only "KYC_Status" and "Product_ID" are case-sensitive
--          and must be double-quoted. Everything else is lowercase.
-- =============================================================

SET search_path TO investment_schema, public;

-- 2a. KYC status: mixed casing (8 variants for 3 real statuses)
SELECT "KYC_Status", COUNT(*) AS accounts
FROM accounts_master
GROUP BY 1 ORDER BY 1;

-- 2b. Possible duplicate customers (same name, different account_id)
--     Assumption: flagged as suspected re-registrations, NOT merged,
--     because different people can share a name.
SELECT LOWER(TRIM(full_name)) AS name_key, COUNT(*) AS n,
       MIN(account_id) AS first_id, MAX(account_id) AS last_id
FROM accounts_master
GROUP BY 1 HAVING COUNT(*) > 1
ORDER BY n DESC;

-- 2c. Duplicate reference codes (gateway retries)
SELECT reference_code, COUNT(*) AS occurrences
FROM wallet_transactions
GROUP BY 1 HAVING COUNT(*) > 1;

-- 2c-detail. Inspect the duplicated rows side by side
SELECT *
FROM wallet_transactions
WHERE reference_code IN (
    SELECT reference_code FROM wallet_transactions
    GROUP BY 1 HAVING COUNT(*) > 1)
ORDER BY reference_code;

-- 2d. Transaction type x status mix (failed/pending rows moved no money)
SELECT txn_type, status, COUNT(*) AS txns
FROM wallet_transactions
GROUP BY 1, 2 ORDER BY 1, 2;

-- 2e. Text dates: DD/MM/YYYY must be converted before any date logic
SELECT value_date, TO_DATE(value_date, 'DD/MM/YYYY') AS real_date
FROM wallet_transactions LIMIT 5;

-- 2f. Holdings where total_principal != units x price (beyond rounding)
--     Assumption: total_principal is treated as the source of truth.
SELECT COUNT(*) AS mismatched_rows
FROM portfolio_holdings
WHERE ABS(units_quantity * unit_price - total_principal) > 1;

-- 2g. Boolean flags stored inconsistently
SELECT is_enabled, COUNT(*) FROM auto_invest_rules GROUP BY 1;
SELECT is_active,  COUNT(*) FROM payment_methods   GROUP BY 1;